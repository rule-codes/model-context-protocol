#if HTTP
    import Byte
    import IETF_RFC_4648
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON_RPC
    import Model_Context_Protocol
    import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.HTTP {
        struct Metadata {
            private let headers: IETF.RFC.`9110`.Message.Headers

            init(_ request: IETF.RFC.`9110`.Message.Request<[Byte]>) { headers = request.headers }
        }
    }

    extension ModelContextProtocol.Server.HTTP.Metadata {
        func fault(
            in message: IETF.RFC.`8259`.Value,
            for server: ModelContextProtocol.Server
        ) -> JSON_RPC::JSONRPC.Error? {
            do throws(JSON_RPC::JSONRPC.Error) {
                try check(message, for: server)
                return nil
            } catch {
                return error
            }
        }

        private func check(
            _ message: IETF.RFC.`8259`.Value,
            for server: ModelContextProtocol.Server
        ) throws(JSON_RPC::JSONRPC.Error) {
            let parameters = message["params"]
            let key = ModelContextProtocol.Meta.Key.protocolVersion
            guard let version = parameters?["_meta"]?[key]?.string else {
                throw JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "missing \(key)")
            }
            try match(.protocolVersion, version, isEncoded: false)
            let method = message["method"]?.string ?? ""
            try match(.messageMethod, method, isEncoded: false)
            switch ModelContextProtocol.Method(rawValue: method) {
            case .toolsCall:
                let name = parameters?["name"]?.string ?? ""
                try match(.messageTarget, name, isEncoded: true)
                guard let tool = server.tools.first(where: { $0.definition.name == name }) else { return }
                try checkArguments(parameters?["arguments"], against: tool.definition.inputSchema)

            case .promptsGet: try match(.messageTarget, parameters?["name"]?.string ?? "", isEncoded: true)
            case .resourcesRead: try match(.messageTarget, parameters?["uri"]?.string ?? "", isEncoded: true)
            default: break
            }
        }

        private func checkArguments(
            _ arguments: IETF.RFC.`8259`.Value?,
            against schema: IETF.RFC.`8259`.Value
        ) throws(JSON_RPC::JSONRPC.Error) {
            guard let properties = schema["properties"]?.object else { return }
            for property in properties {
                let argument = arguments?[property.key]
                try checkArguments(argument, against: property.value)
                guard let name = property.value["x-mcp-header"]?.string else { continue }
                let field = IETF.RFC.`9110`.Field.Name.parameter(name)
                switch argument {
                case .some(.string(let text)): try match(field, text, isEncoded: true)
                case .some(.bool(let flag)): try match(field, flag ? "true" : "false", isEncoded: true)

                case .some(.number(let number)):
                    guard let text = try value(of: field, isEncoded: true), Double(text) == number.double else {
                        throw Self.mismatch(field)
                    }

                default:
                    if !headers[field].isEmpty { throw Self.mismatch(field) }
                }
            }
        }

        private func match(
            _ field: IETF.RFC.`9110`.Field.Name,
            _ expected: String,
            isEncoded: Bool
        ) throws(JSON_RPC::JSONRPC.Error) {
            guard try value(of: field, isEncoded: isEncoded) == expected else { throw Self.mismatch(field) }
        }

        private func value(
            of field: IETF.RFC.`9110`.Field.Name,
            isEncoded: Bool
        ) throws(JSON_RPC::JSONRPC.Error) -> String? {
            let values = headers[field]
            guard values.count == 1, values[0].text.utf8.allSatisfy({ $0 == 0x09 || 0x20...0x7E ~= $0 }) else {
                throw Self.mismatch(field)
            }
            let text = values[0].text
            guard isEncoded, text.hasPrefix("=?base64?"), text.hasSuffix("?="), text.utf8.count >= 11 else { return text }
            let encoded = text.dropFirst(9).dropLast(2)
            guard let bytes = IETF.RFC.`4648`.Base64.decode(encoded) else { throw Self.mismatch(field) }
            return String(decoding: bytes, as: UTF8.self)
        }

        private static func mismatch(_ field: IETF.RFC.`9110`.Field.Name) -> JSON_RPC::JSONRPC.Error {
            JSON_RPC::JSONRPC.Error(
                code: .headerMismatch,
                message: "Header mismatch: \(field) is missing or does not match the body"
            )
        }
    }
#endif
