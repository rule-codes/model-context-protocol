#if HTTP
    import Async_Promise
    import JSON_RPC
    import Lock
    import Model_Context_Protocol_Server
    import Synchronization

    extension ModelContextProtocol.Server.HTTP {
        final class Events: Sendable {
            let name: Int?
            private let retained: Int

            // SAFETY: lines are added by synchronous code on any thread, so an actor cannot hold them; the lines, the readers and the end change together.
            private let state = Lock(State())

            init() {
                name = nil
                retained = 0
            }

            init(name: Int, retained: Int) {
                self.name = name
                self.retained = retained
            }
        }
    }

    extension ModelContextProtocol.Server.HTTP.Events {
        var isFinished: Bool { state.withLock { $0.isFinished } }

        func append(_ line: String) {
            let gate = state.withLock { state in
                add(line, to: &state)
                return state.renew()
            }
            gate.open()
        }

        func finish(_ response: JSON_RPC::JSONRPC.Response?) {
            finish(line: response.map { ModelContextProtocol.Server.Connection.line($0) }, response)
        }

        func finish(line: String?, _ response: JSON_RPC::JSONRPC.Response? = nil) {
            let gate = state.withLock { state in
                if let line { add(line, to: &state) }
                state.response = response
                state.isFinished = true
                return state.renew()
            }
            gate.open()
        }

        private func add(_ line: String, to state: inout State) {
            state.entries.append((state.next, line))
            state.next += 1
            guard name != nil else { return }
            let surplus = state.entries.count - retained
            guard surplus > 0 else { return }
            let isRead = state.reader != nil
            let delivered = state.delivered
            state.entries.removeFirst(state.entries.prefix(surplus).prefix { !isRead || $0.index < delivered }.count)
        }
    }

    extension ModelContextProtocol.Server.HTTP.Events {
        private enum Step {
            case entry(Int, String)
            case wait(Async.Gate)
            case over
        }

        func first() async -> First {
            while !_Concurrency::Task.isCancelled {
                let (first, gate) = state.withLock { state -> (First?, Async.Gate) in
                    if state.isFinished, state.entries.count <= 1 { return (.response(state.response), state.gate) }
                    return (state.entries.isEmpty ? nil : .messages, state.gate)
                }
                if let first { return first }
                await Self.wait(gate)
            }
            return .response(nil)
        }

        func read(
            after last: Int? = nil,
            whenGone: @escaping @Sendable () -> Void = {}
        ) -> Reading? {
            let place = state.withLock { state -> (reader: Int, start: Int)? in
                let start: Int
                if let last {
                    guard last < state.next, last + 1 >= state.entries.first?.index ?? state.next else { return nil }
                    start = last + 1
                } else {
                    guard state.reader == nil else { return nil }
                    start = state.delivered
                }
                state.readers += 1
                state.reader = state.readers
                return (state.readers, start)
            }
            guard let place else { return nil }
            wake()
            return Reading(lease: Reading.Lease(events: self, reader: place.reader, whenGone: whenGone), start: place.start)
        }

        func next(from index: Int, for reader: Int?) async -> (index: Int, line: String)? {
            while !_Concurrency::Task.isCancelled {
                switch step(from: index, for: reader) {
                case .entry(let index, let line): return (index, line)
                case .over: return nil
                case .wait(let gate): await Self.wait(gate)
                }
            }
            return nil
        }

        private func step(from index: Int, for reader: Int?) -> Step {
            state.withLock { state in
                guard state.reader == reader else { return .over }
                guard let place = state.entries.firstIndex(where: { $0.index >= index }) else {
                    return state.isFinished ? .over : .wait(state.gate)
                }
                let entry = state.entries[place]
                state.delivered = max(state.delivered, entry.index + 1)
                if name == nil { state.entries.removeSubrange(...place) }
                return .entry(entry.index, entry.line)
            }
        }

        func leave(_ reader: Int) {
            state.withLock { if $0.reader == reader { $0.reader = nil } }
        }

        private func wake() { state.withLock { $0.renew() }.open() }

        private static func wait(_ gate: Async.Gate) async {
            await withTaskCancellationHandler {
                await gate.wait()
            } onCancel: {
                gate.open()
            }
        }
    }
#endif
