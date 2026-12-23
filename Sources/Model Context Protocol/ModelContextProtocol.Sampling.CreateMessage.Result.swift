public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling.CreateMessage {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var role: ModelContextProtocol.Role
        public var content: ModelContextProtocol.Sampling.Message.Body
        public var model: String
        public var stopReason: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            role: ModelContextProtocol.Role,
            content: ModelContextProtocol.Sampling.Message.Body,
            model: String,
            stopReason: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.role = role
            self.content = content
            self.model = model
            self.stopReason = stopReason
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Sampling.CreateMessage.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let role = try reader.required("role") { $0.string.flatMap(ModelContextProtocol.Role.init(rawValue:)) }
        let content: ModelContextProtocol.Sampling.Message.Body = try reader.node("content")
        let model = try reader.string("model")
        let stopReason = try reader.string(ifPresent: "stopReason")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(role: role, content: content, model: model, stopReason: stopReason, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("role", role)
        try writer.node("content", content)
        writer.string("model", model)
        writer.string("stopReason", stopReason)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
