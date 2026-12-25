import Async_Promise
import IETF_RFC_3986
import IETF_RFC_8259
import JSON
package import JSON_RPC
import Lock
public import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server {
    public final class Connection: Sendable {
        let instance: Instance
        let isLive: Bool
        let send: @Sendable (String) -> Void

        // SAFETY: lines arrive and leave in synchronous code on any thread, so an actor cannot hold this state; its fields change together.
        let state = Lock(State())

        package init(to instance: Instance, isLive: Bool, send: @escaping @Sendable (String) -> Void) {
            self.instance = instance
            self.isLive = isLive
            self.send = send
            if isLive { instance.join(self) }
        }

        public convenience init(to instance: Instance, send: @escaping @Sendable (String) -> Void) {
            self.init(to: instance, isLive: true, send: send)
        }
    }
}

extension ModelContextProtocol.Server.Connection {
    public func receive(_ line: String) {
        let send = send
        switch accept(line, to: send) {
        case .nothing: break
        case .refused(let response), .answered(let response): send(Self.line(response))
        case .called(let call): call.start { if let response = $0 { send(Self.line(response)) } }

        case .batch(let calls, let refused):
            ModelContextProtocol.Server.Call.start(calls, after: refused) { responses in
                if !responses.isEmpty { send(Self.line(responses)) }
            }
        }
    }

    public func finish() async {
        let idle = state.withLock { state -> Async.Gate? in
            state.isClosed = true
            guard !state.running.isEmpty else { return nil }
            let gate = state.idle ?? Async.Gate()
            state.idle = gate
            return gate
        }
        release()
        await idle?.wait()
        close()
    }

    public func close() {
        let running = state.withLock { state in
            state.isClosed = true
            return state.running.filter { state.listeners[$0.key] == nil }.values
        }
        release()
        for exchange in running { exchange.cancel() }
        instance.leave(self)
    }

    private func release() {
        let (asked, listeners, works) = state.withLock { state in
            defer { state.asked = [:] }
            return (state.asked.values, state.listeners.values, state.works.values)
        }
        for promise in asked { promise.fulfill(.failure(.gone)) }
        for listener in listeners { listener.end.open() }
        for (work, exchange) in works {
            work.end(.cancelled, .failure(.cancelled))
            exchange.cancel()
        }
    }
}

extension ModelContextProtocol.Server.Connection {
    var level: ModelContextProtocol.Logging.Level? { state.withLock { $0.level } }

    func tell(_ change: ModelContextProtocol.Server.Change) {
        let (version, listeners) = state.withLock { state in
            let isTold =
                switch change {
                case .tools: state.declared?.tools
                case .prompts: state.declared?.prompts
                case .resources: state.declared?.resources
                case .resource(let uri): state.subscriptions.contains(uri.value)
                }
            return (isTold == true ? state.version : nil, Swift.Array(state.listeners.values))
        }
        if let version, let line = change.line(in: version) { send(line) }
        for listener in listeners { listener.tell(change) }
    }

    func forget(_ id: JSON_RPC::JSONRPC.ID) {
        let idle = state.withLock { state in
            state.running[id] = nil
            return state.running.isEmpty ? state.idle : nil
        }
        idle?.open()
    }

    func ask<Question: ModelContextProtocol.Request>(
        _ question: Question,
        in version: ModelContextProtocol.Version,
        send: @Sendable (String) -> Void
    ) async throws(JSON_RPC::JSONRPC.Error) -> Question.Answer {
        let promise = Async.Promise<Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>>()
        let id = state.withLock { state -> JSON_RPC::JSONRPC.ID? in
            guard isLive, !state.isClosed else { return nil }
            state.questions += 1
            let id = JSON_RPC::JSONRPC.ID.number(IETF.RFC.`8259`.Number(state.questions))
            state.asked[id] = promise
            return id
        }
        guard let id else { throw .gone }
        defer { state.withLock { $0.asked[id] = nil } }
        send(Self.line(try question.request(id: id, in: version)))
        let result = await withTaskCancellationHandler {
            await promise.value()
        } onCancel: {
            promise.fulfill(.failure(.cancelled))
        }
        if case .failure(.cancelled) = result, _Concurrency::Task.isCancelled,
            let line = Self.line(ModelContextProtocol.Cancellation(requestID: id), in: version)
        {
            send(line)
        }
        return try Question.answer(of: JSON_RPC::JSONRPC.Response(id: id, result: result), in: version)
    }
}

extension ModelContextProtocol.Server.Connection {
    package static let unheard: @Sendable (String) -> Void = { _ in }

    package static func line(_ response: JSON_RPC::JSONRPC.Response) -> String { JSON(response.value).serialize() }

    package static func line(_ responses: [JSON_RPC::JSONRPC.Response]) -> String {
        JSON(.array(IETF.RFC.`8259`.Array(responses.map(\.value)))).serialize()
    }

    static func line(_ request: JSON_RPC::JSONRPC.Request) -> String { JSON(request.value).serialize() }

    static func line<Notification: ModelContextProtocol.Notification>(
        _ notification: Notification,
        in version: ModelContextProtocol.Version
    ) -> String? {
        do throws(JSON_RPC::JSONRPC.Error) {
            return line(try notification.notification(in: version))
        } catch {
            return nil
        }
    }
}
