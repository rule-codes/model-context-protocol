#if HTTP
    public import Byte
    public import HTTP_Server
    public import IETF_RFC_9110
    public import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server {
        // UNFROZEN: the HTTP host of a server will gain settings beyond its gates and sessions.
        public struct HTTP: Sendable {
            public let instance: ModelContextProtocol.Server.Instance
            public let sessions: ModelContextProtocol.Server.HTTP.Sessions?
            public var gates: [ModelContextProtocol.Server.Gate]

            public init(
                _ instance: ModelContextProtocol.Server.Instance,
                sessions: ModelContextProtocol.Server.HTTP.Sessions? = nil,
                gates: [ModelContextProtocol.Server.Gate] = []
            ) {
                self.instance = instance
                self.sessions = sessions
                self.gates = gates
            }

            public init(server: ModelContextProtocol.Server, gates: [ModelContextProtocol.Server.Gate] = []) {
                self.init(ModelContextProtocol.Server.Instance(server), gates: gates)
            }
        }
    }

    extension ModelContextProtocol.Server.HTTP {
        public var server: ModelContextProtocol.Server { instance.server }

        public func respond(
            to request: IETF.RFC.`9110`.Message.Request<[Byte]>
        ) async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            guard case .whole(let response) = await answer(request, isWhole: true) else {
                return Self.unstored(Self.empty(.notAcceptable))
            }
            return response
        }

        public func answer(
            to request: IETF.RFC.`9110`.Message.Request<[Byte]>
        ) async -> HTTP_Server::HTTP.Server.Answer {
            await answer(request, isWhole: false)
        }
    }

    extension ModelContextProtocol.Server.HTTP {
        private func answer(
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>,
            isWhole: Bool
        ) async -> HTTP_Server::HTTP.Server.Answer {
            for gate in gates {
                if let refusal = await gate.refuse(request) { return .whole(Self.unstored(refusal)) }
            }
            if !request.headers[.origin].isEmpty, !gates.contains(where: \.checksOrigin) {
                return .whole(Self.unstored(Self.empty(.forbidden)))
            }
            return switch await handle(request, isWhole: isWhole) {
            case .whole(let response): .whole(Self.unstored(response))
            case .streamed(let response): .streamed(Self.unstored(response))
            }
        }

        private func handle(
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>,
            isWhole: Bool
        ) async -> HTTP_Server::HTTP.Server.Answer {
            switch (request.method, sessions) {
            case (.post, _):
                guard let form = Form(request, isWhole: isWhole) else { return .whole(Self.empty(.notAcceptable)) }
                return await post(request, as: form)

            case (.get, .some(let sessions)) where !isWhole: return resume(request, in: sessions)
            case (.delete, .some(let sessions)): return .whole(end(request, in: sessions))

            default:
                let allowed = IETF.RFC.`9110`.Field.Value(unchecked: sessions == nil ? "POST" : "GET, POST, DELETE")
                return .whole(
                    IETF.RFC.`9110`.Message.Response(
                        status: .methodNotAllowed,
                        headers: [IETF.RFC.`9110`.Field(name: .allow, value: allowed)],
                        content: []
                    )
                )
            }
        }

        static func unstored<Content>(
            _ response: IETF.RFC.`9110`.Message.Response<Content>
        ) -> IETF.RFC.`9110`.Message.Response<Content> {
            var response = response
            response.headers.remove(.cacheControl)
            response.headers.append(IETF.RFC.`9110`.Field(name: .cacheControl, value: noStore))
            return response
        }

        static func empty(_ status: IETF.RFC.`9110`.Status) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            IETF.RFC.`9110`.Message.Response(status: status, content: [])
        }

        static func json(
            _ status: IETF.RFC.`9110`.Status,
            _ text: String
        ) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            IETF.RFC.`9110`.Message.Response(
                status: status,
                headers: [IETF.RFC.`9110`.Field(name: .contentType, value: applicationJSON)],
                content: [Byte](utf8: text)
            )
        }

        static func streamed(_ reading: Events.Reading) -> HTTP_Server::HTTP.Server.Answer {
            .streamed(
                IETF.RFC.`9110`.Message.Response(
                    status: .ok,
                    headers: [
                        IETF.RFC.`9110`.Field(name: .contentType, value: eventStream),
                        IETF.RFC.`9110`.Field(name: .accelBuffering, value: unbuffered),
                    ],
                    content: reading
                )
            )
        }

        static let noStore = IETF.RFC.`9110`.Field.Value(unchecked: "no-store")
        static let applicationJSON = IETF.RFC.`9110`.Field.Value(unchecked: "application/json")
        static let eventStream = IETF.RFC.`9110`.Field.Value(unchecked: "text/event-stream")
        static let unbuffered = IETF.RFC.`9110`.Field.Value(unchecked: "no")
    }
#endif
