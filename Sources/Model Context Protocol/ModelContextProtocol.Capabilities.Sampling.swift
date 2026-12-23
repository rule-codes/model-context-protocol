public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Capabilities {
    @frozen public struct Sampling: ModelContextProtocol.Representable {
        public var context: IETF.RFC.`8259`.Object?
        public var tools: IETF.RFC.`8259`.Object?
        public var other: IETF.RFC.`8259`.Object

        public init(
            context: IETF.RFC.`8259`.Object? = nil,
            tools: IETF.RFC.`8259`.Object? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.context = context
            self.tools = tools
            self.other = other
        }
    }
}

extension ModelContextProtocol.Capabilities.Sampling {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let context: IETF.RFC.`8259`.Object? = version >= .`2025-11-25` ? try reader.object(ifPresent: "context") : nil
        let tools: IETF.RFC.`8259`.Object? = version >= .`2025-11-25` ? try reader.object(ifPresent: "tools") : nil
        self.init(context: context, tools: tools, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        if version >= .`2025-11-25` { writer.object("context", context) }
        if version >= .`2025-11-25` { writer.object("tools", tools) }
        return writer.value(keeping: other)
    }
}
