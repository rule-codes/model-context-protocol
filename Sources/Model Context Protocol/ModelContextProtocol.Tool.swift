public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Tool: ModelContextProtocol.Representable {
        public var name: String
        public var title: String?
        public var description: String?
        public var inputSchema: IETF.RFC.`8259`.Value
        public var outputSchema: IETF.RFC.`8259`.Value?
        public var annotations: ModelContextProtocol.Tool.Annotations?
        public var icons: [ModelContextProtocol.Icon]?
        public var execution: ModelContextProtocol.Tool.Execution?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            name: String,
            title: String? = nil,
            description: String? = nil,
            inputSchema: IETF.RFC.`8259`.Value,
            outputSchema: IETF.RFC.`8259`.Value? = nil,
            annotations: ModelContextProtocol.Tool.Annotations? = nil,
            icons: [ModelContextProtocol.Icon]? = nil,
            execution: ModelContextProtocol.Tool.Execution? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.name = name
            self.title = title
            self.description = description
            self.inputSchema = inputSchema
            self.outputSchema = outputSchema
            self.annotations = annotations
            self.icons = icons
            self.execution = execution
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Tool {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let name = try reader.string("name")
        let inputSchema = try reader.required("inputSchema") { $0.object == nil ? nil : $0 }
        self.init(name: name, inputSchema: inputSchema)
        description = try reader.string(ifPresent: "description")
        if version >= .`2025-03-26` { annotations = try reader.node(ifPresent: "annotations") }
        if version >= .`2025-06-18` {
            title = try reader.string(ifPresent: "title")
            outputSchema = try reader.optional("outputSchema") { $0.object == nil ? nil : $0 }
            meta = try reader.node(ifPresent: "_meta")
        }
        if version >= .`2025-11-25` { icons = try reader.nodes(ifPresent: "icons") }
        if version == .`2025-11-25` { execution = try reader.node(ifPresent: "execution") }
        other = reader.other
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("name", name)
        if version >= .`2025-06-18` { writer.string("title", title) }
        writer.string("description", description)
        writer.put("inputSchema", inputSchema)
        if version >= .`2025-06-18` { writer.put("outputSchema", outputSchema) }
        if version >= .`2025-03-26` { try writer.node("annotations", annotations) }
        if version >= .`2025-11-25` { try writer.nodes("icons", icons) }
        if version == .`2025-11-25` { try writer.node("execution", execution) }
        if version >= .`2025-06-18` { try writer.node("_meta", meta) }
        return writer.value(keeping: other)
    }
}
