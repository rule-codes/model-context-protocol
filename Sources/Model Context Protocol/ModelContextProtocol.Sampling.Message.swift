public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling {
    @frozen public struct Message: ModelContextProtocol.Representable {
        public var role: ModelContextProtocol.Role
        public var content: ModelContextProtocol.Sampling.Message.Body
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            role: ModelContextProtocol.Role,
            content: ModelContextProtocol.Sampling.Message.Body,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.role = role
            self.content = content
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Sampling.Message {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let role = try reader.required("role") { $0.string.flatMap(ModelContextProtocol.Role.init(rawValue:)) }
        let content: ModelContextProtocol.Sampling.Message.Body = try reader.node("content")
        let meta: ModelContextProtocol.Meta? = version >= .`2025-11-25` ? try reader.node(ifPresent: "_meta") : nil
        self.init(role: role, content: content, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("role", role)
        try writer.node("content", content)
        if version >= .`2025-11-25` { try writer.node("_meta", meta) }
        return writer.value(keeping: other)
    }
}
