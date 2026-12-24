#if HTTP
    import Byte
    import HTTP_Server
    import IETF_RFC_9110
    import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.HTTP {
        func resume(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> HTTP_Server::HTTP.Server.Answer {
            guard Form.accepts(request).events else { return .whole(Self.empty(.notAcceptable)) }
            guard let sessions else { return .whole(Self.empty(.methodNotAllowed)) }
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

        func end(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            guard let sessions else { return Self.empty(.methodNotAllowed) }
            switch sessions.find(request) {
            case .failure(let missing): return Self.empty(missing.status)

            case .success(let session):
                sessions.drop(session)
                return Self.empty(.noContent)
            }
        }
    }
#endif
