public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Completion: ModelContextProtocol.Request {
        public var reference: ModelContextProtocol.Completion.Reference
        public var argument: ModelContextProtocol.Completion.Argument
        public var context: ModelContextProtocol.Completion.Context?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            reference: ModelContextProtocol.Completion.Reference,
            argument: ModelContextProtocol.Completion.Argument,
            context: ModelContextProtocol.Completion.Context? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.reference = reference
            self.argument = argument
            self.context = context
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Completion {
    public typealias Answer = ModelContextProtocol.Completion.Result

    public static let method = ModelContextProtocol.Method.completionComplete
}

extension ModelContextProtocol.Completion {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let reference: ModelContextProtocol.Completion.Reference = try reader.node("ref")
        let argument: ModelContextProtocol.Completion.Argument = try reader.node("argument")
        let context: ModelContextProtocol.Completion.Context? = version >= .`2025-06-18` ? try reader.node(ifPresent: "context") : nil
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(reference: reference, argument: argument, context: context, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("ref", reference)
        try writer.node("argument", argument)
        if version >= .`2025-06-18` { try writer.node("context", context) }
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
