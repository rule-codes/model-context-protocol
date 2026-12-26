public import JSON

extension JSON.Shape.Member {
    public var schema: JSON {
        var definitions: [(String, JSON)] = []
        let schema = written(defining: &definitions)
        guard !definitions.isEmpty, let members = schema.object else { return schema }
        return .object(members.map { ($0.key, $0.value) } + [("$defs", .object(definitions))])
    }

    func written(defining definitions: inout [(String, JSON)]) -> JSON {
        let schema = shape.written(defining: &definitions)
        guard let description, let members = schema.object else { return schema }
        return .object(members.map { ($0.key, $0.value) } + [("description", .string(description))])
    }
}
