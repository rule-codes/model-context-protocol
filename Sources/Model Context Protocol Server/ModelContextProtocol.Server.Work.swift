import Async_Promise
import IETF_RFC_3339
import IETF_RFC_8259
import JSON_RPC
import Lock
import Model_Context_Protocol
import Synchronization
import Time

extension ModelContextProtocol.Server {
    final class Work: Sendable {
        let id: String
        let started: Time.Instant
        let now: @Sendable () -> Time.Instant
        let told: @Sendable (ModelContextProtocol.Task) -> Void
        let outcome = Async.Promise<Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>>()

        // SAFETY: a task is read, cancelled and moved on by synchronous code on any thread, so an actor cannot hold it; its fields change together.
        private let state: Lock<State>

        init(
            _ tasks: ModelContextProtocol.Server.Tasks,
            milliseconds: Int?,
            told: @escaping @Sendable (ModelContextProtocol.Task) -> Void
        ) throws(JSON_RPC::JSONRPC.Error) {
            id = tasks.unguessable()
            started = tasks.now()
            now = tasks.now
            self.told = told
            guard let created = Self.time(started) else {
                throw JSON_RPC::JSONRPC.Error(code: .internalError, message: "The clock's time is outside the years 0000 to 9999")
            }
            state = Lock(
                State(
                    task: ModelContextProtocol.Task(
                        id: id,
                        status: .working,
                        createdAt: created,
                        lastUpdatedAt: created,
                        milliseconds: min(max(milliseconds ?? .max, 0), Self.milliseconds(tasks.longest)),
                        pollIntervalMilliseconds: tasks.poll.map(Self.milliseconds)
                    )
                )
            )
        }
    }
}

extension ModelContextProtocol.Server.Work {
    static func time(_ instant: Time.Instant) -> IETF.RFC.`3339`.DateTime? {
        do throws(IETF.RFC.`3339`.DateTime.Error) {
            return try IETF.RFC.`3339`.DateTime(instant, precision: 3)
        } catch {
            return nil
        }
    }

    static func milliseconds(_ duration: Duration) -> Int { Int(clamping: duration.attoseconds / 1_000_000_000_000_000) }

    var task: ModelContextProtocol.Task { state.withLock { $0.task } }

    var isOver: Bool { task.status.isTerminal }

    func isExpired(at now: Time.Instant) -> Bool {
        guard let milliseconds = task.milliseconds else { return false }
        let seconds = Int128(now.seconds) - Int128(started.seconds)
        let nanoseconds = Int128(now.nanoseconds) - Int128(started.nanoseconds)
        return seconds * 1_000_000_000 + nanoseconds >= Int128(milliseconds) * 1_000_000
    }
}

extension ModelContextProtocol.Server.Work {
    func pause() {
        let task = state.withLock { state -> ModelContextProtocol.Task? in
            state.questions += 1
            return state.questions == 1 ? state.move(to: .inputRequired, at: Self.time(now())) : nil
        }
        if let task { told(task) }
    }

    func resume() {
        let task = state.withLock { state -> ModelContextProtocol.Task? in
            state.questions -= 1
            return state.questions == 0 ? state.move(to: .working, at: Self.time(now())) : nil
        }
        if let task { told(task) }
    }

    @discardableResult
    func end(
        _ status: ModelContextProtocol.Task.Status,
        _ result: Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>,
        message: String? = nil
    ) -> ModelContextProtocol.Task? {
        let task = state.withLock { $0.move(to: status, at: Self.time(now()), message: message) }
        guard let task else { return nil }
        outcome.fulfill(result)
        told(task)
        return task
    }
}

extension ModelContextProtocol.Server.Work {
    func queue(_ line: String) {
        let route = state.withLock { state in
            if state.route == nil { state.queued.append(line) }
            return state.route?.send
        }
        route?(line)
    }

    func notify(_ line: String, otherwise send: @Sendable (String) -> Void) {
        let route = state.withLock { $0.route?.send }
        if let route { route(line) } else { send(line) }
    }

    func open(_ id: JSON_RPC::JSONRPC.ID, _ send: @escaping @Sendable (String) -> Void) {
        let queued = state.withLock { state in
            state.route = (id, send)
            defer { state.queued = [] }
            return state.queued
        }
        for line in queued { send(line) }
    }

    func tell(_ waiting: Async.Promise<Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>>) {
        outcome.wait { waiting.fulfill($0) }
    }

    func close(_ id: JSON_RPC::JSONRPC.ID) {
        state.withLock { if $0.route?.id == id { $0.route = nil } }
    }
}
