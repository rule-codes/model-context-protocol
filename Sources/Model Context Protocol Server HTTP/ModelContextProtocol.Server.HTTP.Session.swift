#if HTTP
    import Lock
    import Model_Context_Protocol_Server
    import Synchronization

    extension ModelContextProtocol.Server.HTTP {
        final class Session: Sendable {
            let name: String
            let owner: String?
            let standing: Events
            let connection: ModelContextProtocol.Server.Connection
            private let retained: Int

            // SAFETY: streams are opened and found by synchronous code on any thread; the streams, their order and their number change together.
            private let state = Lock<(streams: [Int: Events], order: [Int], last: Int)>(([:], [], 0))

            init(name: String, owner: String?, retained: Int, instance: ModelContextProtocol.Server.Instance) {
                let standing = Events(name: 0, retained: retained)
                self.name = name
                self.owner = owner
                self.retained = retained
                self.standing = standing
                connection = ModelContextProtocol.Server.Connection(to: instance) { standing.append($0) }
            }
        }
    }

    extension ModelContextProtocol.Server.HTTP.Session {
        private static var kept: Int { 16 }

        func open() -> ModelContextProtocol.Server.HTTP.Events {
            state.withLock { state in
                state.last += 1
                let events = ModelContextProtocol.Server.HTTP.Events(name: state.last, retained: retained)
                state.streams[state.last] = events
                state.order.append(state.last)
                let finished = state.order.filter { state.streams[$0]?.isFinished != false }
                for name in finished.dropLast(Self.kept) { state.streams[name] = nil }
                state.order.removeAll { state.streams[$0] == nil }
                return events
            }
        }

        func stream(_ name: Int) -> ModelContextProtocol.Server.HTTP.Events? {
            name == 0 ? standing : state.withLock { $0.streams[name] }
        }

        func forget(_ events: ModelContextProtocol.Server.HTTP.Events) {
            if let name = events.name {
                state.withLock { state in
                    state.streams[name] = nil
                    state.order.removeAll { $0 == name }
                }
            }
        }

        func close() {
            connection.close()
            standing.finish(line: nil)
            let streams = state.withLock { $0.streams.values }
            for stream in streams where !stream.isFinished { stream.finish(line: nil) }
        }
    }
#endif
