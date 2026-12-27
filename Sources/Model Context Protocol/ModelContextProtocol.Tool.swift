public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol {
    @Memberwise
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
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Tool {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let name = try reader.string("name")
        let inputSchema = IETF.RFC.`8259`.Value.object(try reader.required("inputSchema", \.object))
        self.init(name: name, inputSchema: inputSchema)
        description = try reader.string(ifPresent: "description")
        if version >= .`2025-03-26` { annotations = try reader.node(ifPresent: "annotations") }
        if version >= .`2025-06-18` {
            title = try reader.string(ifPresent: "title")
            outputSchema = try reader.object(ifPresent: "outputSchema").map(IETF.RFC.`8259`.Value.object)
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
