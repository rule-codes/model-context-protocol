#if HTTP
    import Byte
    import HTTP_Server
    import IETF_RFC_9110
    import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.HTTP {
        func resume(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>, in sessions: Sessions) -> HTTP_Server::HTTP.Server.Answer {
            guard Form.accepts(request).events else { return .whole(Self.empty(.notAcceptable)) }
            let session: Session
            switch sessions.find(request) {
            case .failure(let missing): return .whole(Self.empty(missing.status))
            case .success(let found): session = found
            }
            guard let last = request.headers[.lastEventID].first?.text else {
                return session.standing.read().map(Self.streamed) ?? .whole(Self.empty(.conflict))
            }
            let parts = last.split(separator: "-").map { Int($0) }
            guard parts.count == 2, let name = parts[0], let index = parts[1],
                let reading = session.stream(name)?.read(after: index)
            else { return .whole(Self.empty(.badRequest)) }
            return Self.streamed(reading)
        }

        func end(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>, in sessions: Sessions) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            switch sessions.find(request) {
            case .failure(let missing): return Self.empty(missing.status)

            case .success(let session):
                sessions.drop(session)
                return Self.empty(.noContent)
            }
        }
    }
#endif
