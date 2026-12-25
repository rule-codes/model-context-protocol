public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol.Capabilities {
    @Memberwise
    @frozen public struct Client: ModelContextProtocol.Representable {
        public var experimental: IETF.RFC.`8259`.Object?
        public var roots: ModelContextProtocol.Capabilities.Roots?
        public var sampling: ModelContextProtocol.Capabilities.Sampling?
        public var elicitation: ModelContextProtocol.Capabilities.Elicitation?
        public var tasks: IETF.RFC.`8259`.Object?
        public var extensions: IETF.RFC.`8259`.Object?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Capabilities.Client {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let experimental: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "experimental")
        let roots: ModelContextProtocol.Capabilities.Roots? = try reader.node(ifPresent: "roots")
        let sampling: ModelContextProtocol.Capabilities.Sampling? = try reader.node(ifPresent: "sampling")
        let elicitation: ModelContextProtocol.Capabilities.Elicitation? = version >= .`2025-06-18` ? try reader.node(ifPresent: "elicitation") : nil
        let tasks: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "tasks")
        let extensions: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "extensions")
        self.init(experimental: experimental, roots: roots, sampling: sampling, elicitation: elicitation, tasks: tasks, extensions: extensions, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.object("experimental", experimental)
        try writer.node("roots", roots)
        try writer.node("sampling", sampling)
        if version >= .`2025-06-18` { try writer.node("elicitation", elicitation) }
        writer.object("tasks", tasks)
        writer.object("extensions", extensions)
        return writer.value(keeping: other)
    }
}
