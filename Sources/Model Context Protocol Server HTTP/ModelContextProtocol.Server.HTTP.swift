#if HTTP
    public import Byte
    public import Model_Context_Protocol_Server
    public import IETF_RFC_9110

    extension ModelContextProtocol.Server {
        // UNFROZEN: the HTTP host of a server will gain settings beyond its gates.
        public struct HTTP: Sendable {
            public var server: ModelContextProtocol.Server
            public var gates: [ModelContextProtocol.Server.Gate]

            public init(server: ModelContextProtocol.Server, gates: [ModelContextProtocol.Server.Gate] = []) {
                self.server = server
                self.gates = gates
            }
        }
    }

    extension ModelContextProtocol.Server.HTTP {
        public func respond(
            to request: IETF.RFC.`9110`.Message.Request<[Byte]>
        ) async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            var response = await answer(request)
            response.headers.remove(.cacheControl)
            response.headers.append(IETF.RFC.`9110`.Field(name: .cacheControl, value: Self.noStore))
            return response
        }

        func answer(
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>
        ) async -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            for gate in gates {
                if let refusal = await gate.refuse(request) { return refusal }
            }
            guard request.method == .post else {
                return IETF.RFC.`9110`.Message.Response(
                    status: .methodNotAllowed,
                    headers: [IETF.RFC.`9110`.Field(name: .allow, value: Self.post)],
                    content: []
                )
            }
            let line = String(decoding: request.content ?? [], as: UTF8.self)
            switch await server.outcome(of: line) {
            case .answer(let message):
                return Self.json(.ok, ModelContextProtocol.Server.line(message))

            case .refusal(let message):
                return Self.json(.badRequest, ModelContextProtocol.Server.line(message))

            case .none:
                return IETF.RFC.`9110`.Message.Response(status: .accepted, content: [])
            }
        }

        static func json(
            _ status: IETF.RFC.`9110`.Status,
            _ text: String
        ) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            IETF.RFC.`9110`.Message.Response(
                status: status,
                headers: [IETF.RFC.`9110`.Field(name: .contentType, value: Self.applicationJSON)],
                content: [Byte](utf8: text)
            )
        }

        static let noStore = IETF.RFC.`9110`.Field.Value(unchecked: "no-store")
        static let post = IETF.RFC.`9110`.Field.Value(unchecked: "POST")
        static let applicationJSON = IETF.RFC.`9110`.Field.Value(unchecked: "application/json")
    }
#endif
