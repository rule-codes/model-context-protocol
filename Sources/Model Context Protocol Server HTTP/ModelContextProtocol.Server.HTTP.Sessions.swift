#if HTTP
    public import Byte
    public import Cardinal
    public import IETF_RFC_9110
    import Lock
    public import Model_Context_Protocol_Server
    import Synchronization

    extension ModelContextProtocol.Server.HTTP {
        public final class Sessions: Sendable {
            let retained: Int
            private let limit: Int
            private let owner: Owner
            private let unguessable: @Sendable () -> String

            // SAFETY: a session is found and dropped by synchronous code on any thread; the sessions and their order change together.
            private let state = Lock<(sessions: [String: Session], order: [String])>(([:], []))

            public init(
                limit: Cardinal = 1_024,
                retained: Cardinal = 256,
                owner: @escaping Owner = { _ in nil },
                unguessable: @escaping @Sendable () -> String
            ) {
                self.limit = Int(clamping: limit)
                self.retained = Int(clamping: retained)
                self.owner = owner
                self.unguessable = unguessable
            }
        }
    }

    extension ModelContextProtocol.Server.HTTP.Sessions {
        public typealias Owner = @Sendable (IETF.RFC.`9110`.Message.Request<[Byte]>) -> String?
    }

    extension ModelContextProtocol.Server.HTTP.Sessions {
        func new(
            _ instance: ModelContextProtocol.Server.Instance,
            for request: IETF.RFC.`9110`.Message.Request<[Byte]>
        ) -> ModelContextProtocol.Server.HTTP.Session {
            ModelContextProtocol.Server.HTTP.Session(
                name: unguessable(),
                owner: owner(request),
                retained: retained,
                instance: instance
            )
        }

        func keep(_ session: ModelContextProtocol.Server.HTTP.Session) {
            let dropped = state.withLock { state in
                state.sessions[session.name] = session
                state.order.append(session.name)
                guard state.order.count > limit, let oldest = state.order.first else { return nil as ModelContextProtocol.Server.HTTP.Session? }
                state.order.removeFirst()
                return state.sessions.removeValue(forKey: oldest)
            }
            dropped?.close()
        }

        func find(
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>
        ) -> Result<ModelContextProtocol.Server.HTTP.Session, Missing> {
            let names = request.headers[.sessionID].map(\.text)
            guard names.count == 1 else { return .failure(.name) }
            let owner = owner(request)
            let found = state.withLock { state in
                guard let session = state.sessions[names[0]], session.owner == owner else {
                    return nil as ModelContextProtocol.Server.HTTP.Session?
                }
                state.order.removeAll { $0 == names[0] }
                state.order.append(names[0])
                return session
            }
            return found.map(Result.success) ?? .failure(.session)
        }

        func drop(_ session: ModelContextProtocol.Server.HTTP.Session) {
            state.withLock { state in
                state.sessions[session.name] = nil
                state.order.removeAll { $0 == session.name }
            }
            session.close()
        }
    }
#endif
