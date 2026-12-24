#if ClientHTTP
    import Byte
    import IETF_RFC_4648
    import IETF_RFC_8259
    import IETF_RFC_9110
    import Model_Context_Protocol_Client

    extension ModelContextProtocol.Client {
        struct Mirror: Hashable, Sendable {
            let name: IETF.RFC.`9110`.Field.Name
            let path: [String]
        }
    }

    extension ModelContextProtocol.Client.Mirror {
        static let mark = "x-mcp-header"

        static let elsewhere = [
            "items", "prefixItems", "contains", "additionalProperties", "patternProperties", "propertyNames", "dependentSchemas",
            "unevaluatedItems", "unevaluatedProperties", "oneOf", "anyOf", "allOf", "not", "if", "then", "else", "$defs", "definitions",
        ]

        static func all(of schema: IETF.RFC.`8259`.Value) -> [Self]? {
            var mirrors: [Self] = []
            guard schema[mark] == nil, collect(schema, at: [], into: &mirrors) else { return nil }
            return Set(mirrors.map { $0.name.description.lowercased() }).count == mirrors.count ? mirrors : nil
        }

        private static func collect(_ schema: IETF.RFC.`8259`.Value, at path: [String], into mirrors: inout [Self]) -> Bool {
            guard let object = schema.object else { return true }
            for key in elsewhere {
                if let part = object[key], marks(part) { return false }
            }
            for property in object["properties"]?.object ?? IETF.RFC.`8259`.Object() {
                let place = path + [property.key]
                if let mark = property.value[Self.mark] {
                    guard let mirror = Self(mark, of: property.value, at: place) else { return false }
                    mirrors.append(mirror)
                }
                guard collect(property.value, at: place, into: &mirrors) else { return false }
            }
            return true
        }

        private static func marks(_ value: IETF.RFC.`8259`.Value) -> Bool {
            if let array = value.array { return array.contains(where: marks) }
            guard let object = value.object else { return false }
            return object[mark] != nil || object.contains { marks($0.value) }
        }

        private init?(_ mark: IETF.RFC.`8259`.Value, of property: IETF.RFC.`8259`.Value, at path: [String]) {
            guard let name = mark.string, !name.isEmpty, let type = property["type"]?.string,
                ["string", "integer", "boolean"].contains(type)
            else { return nil }
            do throws(IETF.RFC.`9110`.Field.Name.Error) {
                self.name = try IETF.RFC.`9110`.Field.Name("Mcp-Param-" + name)
            } catch {
                return nil
            }
            self.path = path
        }
    }

    extension ModelContextProtocol.Client.Mirror {
        func field(in arguments: IETF.RFC.`8259`.Value) -> IETF.RFC.`9110`.Field? {
            var value: IETF.RFC.`8259`.Value? = arguments
            for step in path { value = value?[step] }
            guard let value else { return nil }
            if let text = value.string { return Self.field(name, text) }
            if let flag = value.bool { return Self.field(name, flag ? "true" : "false") }
            return value.number?.int.map { Self.field(name, String($0)) }
        }

        static func field(_ name: IETF.RFC.`9110`.Field.Name, _ text: String) -> IETF.RFC.`9110`.Field {
            IETF.RFC.`9110`.Field(name: name, value: IETF.RFC.`9110`.Field.Value(unchecked: encoded(text)))
        }

        static func encoded(_ text: String) -> String {
            let isPlain = text.utf8.allSatisfy { $0 == 0x09 || (0x20...0x7E).contains($0) }
            let isPadded = text.first?.isWhitespace == true || text.last?.isWhitespace == true
            let isEncoded = text.hasPrefix("=?base64?") && text.hasSuffix("?=")
            guard !isPlain || isPadded || isEncoded else { return text }
            return "=?base64?" + String.base64([Byte](utf8: text)) + "?="
        }
    }
#endif
