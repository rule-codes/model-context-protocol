public import IETF_RFC_8259

extension ModelContextProtocol {
    @frozen public struct Tool: Sendable, Hashable {
        public var name: String
        public var title: String?
        public var description: String?
        public var inputSchema: IETF.RFC.`8259`.Value
        public var outputSchema: IETF.RFC.`8259`.Value?
        public var annotations: ModelContextProtocol.Tool.Annotations?

        public init(
            name: String,
            title: String? = nil,
            description: String? = nil,
            inputSchema: IETF.RFC.`8259`.Value,
            outputSchema: IETF.RFC.`8259`.Value? = nil,
            annotations: ModelContextProtocol.Tool.Annotations? = nil
        ) {
            self.name = name
            self.title = title
            self.description = description
            self.inputSchema = inputSchema
            self.outputSchema = outputSchema
            self.annotations = annotations
        }
    }
}

extension ModelContextProtocol.Tool {
    public var value: IETF.RFC.`8259`.Value {
        var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        members.reserveCapacity(6)
        members.append(("name", .string(name)))
        if let title { members.append(("title", .string(title))) }
        if let description { members.append(("description", .string(description))) }
        members.append(("inputSchema", inputSchema))
        if let outputSchema { members.append(("outputSchema", outputSchema)) }
        if let annotations { members.append(("annotations", annotations.value)) }
        return .object(IETF.RFC.`8259`.Object(members))
    }
}
