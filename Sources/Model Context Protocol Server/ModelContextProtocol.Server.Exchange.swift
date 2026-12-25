import IETF_RFC_8259
import JSON_RPC
import Lock
import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server {
    package final class Exchange: Sendable {
        let version: ModelContextProtocol.Version
        let memory: ModelContextProtocol.Server.Memory?
        let level: ModelContextProtocol.Logging.Level?
        let work: ModelContextProtocol.Server.Work?
        let connection: ModelContextProtocol.Server.Connection
        let send: @Sendable (String) -> Void

        // SAFETY: cancel() and notify(_:) are called from synchronous code on any thread, so an actor cannot hold this state; its fields change together, which an atomic cannot do.
        private let state = Lock(State())

        init(
            version: ModelContextProtocol.Version,
            memory: ModelContextProtocol.Server.Memory? = nil,
            level: ModelContextProtocol.Logging.Level? = nil,
            work: ModelContextProtocol.Server.Work? = nil,
            connection: ModelContextProtocol.Server.Connection,
            send: @escaping @Sendable (String) -> Void
        ) {
            self.version = version
            self.memory = memory
            self.level = level
            self.work = work
            self.connection = connection
            self.send = send
        }
    }
}

extension ModelContextProtocol.Server.Exchange {
    var isOpen: Bool { state.withLock { $0.phase == .open } }

    var needed: [String: ModelContextProtocol.Input.Request] { state.withLock { $0.needed } }

    func hold(_ running: _Concurrency::Task<Void, Never>) {
        let isCancelled = state.withLock { state in
            state.running = running
            return state.phase == .cancelled
        }
        if isCancelled { running.cancel() }
    }

    func finish() -> Bool {
        state.withLock { state in
            guard state.phase == .open else { return false }
            state.phase = .finished
            return true
        }
    }

    package func cancel() {
        let running = state.withLock { state -> _Concurrency::Task<Void, Never>? in
            guard state.phase == .open else { return nil }
            state.phase = .cancelled
            return state.running
        }
        running?.cancel()
    }
}

extension ModelContextProtocol.Server.Exchange {
    func advance(to progress: Double) -> Bool {
        state.withLock { state in
            if let last = state.progress, progress <= last { return false }
            state.progress = progress
            return true
        }
    }

    func logs(_ level: ModelContextProtocol.Logging.Level) -> Bool {
        guard connection.instance.offer.logs else { return false }
        if version.initializes { return connection.level.map { level >= $0 } ?? true }
        return self.level.map { level >= $0 } ?? false
    }

    func key(of method: ModelContextProtocol.Method, named name: String?) -> String {
        if let name { return name }
        let place = state.withLock { state in
            let place = state.counts[method, default: 0] + 1
            state.counts[method] = place
            return place
        }
        return "\(method)-\(place)"
    }

    func need(_ request: ModelContextProtocol.Input.Request, as key: String) {
        state.withLock { $0.needed[key] = request }
    }
}

extension ModelContextProtocol.Server.Exchange {
    func notify<Notification: ModelContextProtocol.Notification>(_ notification: Notification) {
        guard isOpen,
            let line = ModelContextProtocol.Server.Connection.line(related(notification), in: version)
        else { return }
        if let work { work.notify(line, otherwise: send) } else { send(line) }
    }

    func ask<Question: ModelContextProtocol.Request>(
        _ question: Question
    ) async throws(JSON_RPC::JSONRPC.Error) -> Question.Answer {
        guard isOpen else { throw .cancelled }
        guard let work else { return try await connection.ask(question, in: version, send: send) }
        work.pause()
        defer { work.resume() }
        return try await connection.ask(related(question), in: version, send: work.queue)
    }

    func related<Message: ModelContextProtocol.Message>(_ message: Message) -> Message {
        guard let work else { return message }
        var message = message
        var meta = message.meta ?? ModelContextProtocol.Meta()
        meta.relatedTaskID = work.id
        message.meta = meta
        return message
    }
}
