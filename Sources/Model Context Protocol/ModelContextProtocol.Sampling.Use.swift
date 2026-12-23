public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling {
    @frozen public struct Use: ModelContextProtocol.Representable {
        public var id: String
        public var name: String
        public var input: IETF.RFC.`8259`.Object
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            id: String,
            name: String,
            input: IETF.RFC.`8259`.Object,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.id = id
            self.name = name
            self.input = input
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Sampling.Use {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-11-25`, "a tool use")
        try reader.constant("type", "tool_use")
        let id = try reader.string("id")
        let name = try reader.string("name")
        let input = try reader.required("input", \.object)
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(id: id, name: name, input: input, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2025-11-25`, "a tool use")
        writer.string("type", "tool_use")
        writer.string("id", id)
        writer.string("name", name)
        writer.object("input", input)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
