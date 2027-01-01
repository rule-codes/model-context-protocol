public import JSON

extension JSON.Shape {
    public var schema: JSON {
        var definitions: [(String, JSON)] = []
        let schema = unnamed.written(defining: &definitions)
        if case .named(let name, _) = self { definitions.append((name, schema)) }
        guard !definitions.isEmpty, let members = schema.object else { return schema }
        return .object(members.map { ($0.key, $0.value) } + [("$defs", .object(definitions))])
    }

    func written(defining definitions: inout [(String, JSON)]) -> JSON {
        switch self {
        case .any:
            return .object([])

        case .string:
            return .object([("type", .string("string"))])

        case .boolean:
            return .object([("type", .string("boolean"))])

        case .integer:
            return .object([("type", .string("integer"))])

        case .number:
            return .object([("type", .string("number"))])

        case .array(let element):
            return .object([("type", .string("array")), ("items", element.written(defining: &definitions))])

        case .dictionary(let value):
            return .object([("type", .string("object")), ("additionalProperties", value.written(defining: &definitions))])

        case .choice(let values):
            return .object([("type", .string("string")), ("enum", .array(values.map(JSON.string)))])

        case .union(let shapes):
            return .object([("anyOf", .array(shapes.map { $0.written(defining: &definitions) }))])

        case .optional(let wrapped):
            return .object([("anyOf", .array([wrapped.written(defining: &definitions), .object([("type", .string("null"))])]))])

        case .named(let name, let shape):
            let definition = shape.written(defining: &definitions)
            if !definitions.contains(where: { $0.0 == name }) { definitions.append((name, definition)) }
            return Self.reference(name).written(defining: &definitions)

        case .reference(let name):
            return .object([("$ref", .string("#/$defs/\(name)"))])

        case .object(let members):
            var seen: Set<String> = []
            var properties: [(String, JSON)] = []
            var required: [JSON] = []
            properties.reserveCapacity(members.count)
            required.reserveCapacity(members.count)
            for member in members where seen.insert(member.key).inserted {
                properties.append((member.key, member.written(defining: &definitions)))
                if member.isRequired { required.append(.string(member.key)) }
            }
            var schema: [(String, JSON)] = [("type", .string("object")), ("properties", .object(properties))]
            if !required.isEmpty { schema.append(("required", .array(required))) }
            return .object(schema)
        }
    }
}
