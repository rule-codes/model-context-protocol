#if HTTP
    import Byte
    import HTTP_Server
    import IETF_RFC_9110
    import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.HTTP {
        enum Form {
            case whole
            case json
            case events
        }
    }

    extension ModelContextProtocol.Server.HTTP.Form {
        init?(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>, isWhole: Bool) {
            let accepts = Self.accepts(request)
            guard accepts.json || accepts.events else { return nil }
            self = isWhole ? .whole : accepts.events ? .events : .json
        }

        private static let document = IETF.RFC.`9110`.MediaType(parsing: "application/json")
        private static let stream = IETF.RFC.`9110`.MediaType(parsing: "text/event-stream")

        static func accepts(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) -> (json: Bool, events: Bool) {
            let fields = request.headers[.accept]
            guard !fields.isEmpty else { return (true, false) }
            let field = fields.map(\.text).joined(separator: ", ")
            func takes(_ type: IETF.RFC.`9110`.MediaType?) -> Bool {
                type.map { IETF.RFC.`9110`.Negotiation.selectMediaType(from: [$0], acceptHeader: field) != nil } ?? false
            }
            return (takes(document), takes(stream))
        }
    }
#endif
