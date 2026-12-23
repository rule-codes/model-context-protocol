public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Elicitation.Create {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var action: ModelContextProtocol.Elicitation.Action
        public var content: IETF.RFC.`8259`.Object?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            action: ModelContextProtocol.Elicitation.Action,
            content: IETF.RFC.`8259`.Object? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.action = action
            self.content = content
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Elicitation.Create.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-06-18`, "elicitation")
        let action = try reader.required("action") {
            $0.string.flatMap(ModelContextProtocol.Elicitation.Action.init(rawValue:))
        }
        let content = try reader.object(ifPresent: "content")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(action: action, content: content, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2025-06-18`, "elicitation")
        writer.string("action", action.rawValue)
        writer.object("content", content)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
