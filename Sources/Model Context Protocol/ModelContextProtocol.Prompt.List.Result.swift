public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol.Prompt.List {
    @Memberwise
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var prompts: [ModelContextProtocol.Prompt]
        public var nextCursor: String?
        public var cache: ModelContextProtocol.Cache = ModelContextProtocol.Cache()
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Prompt.List.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let prompts: [ModelContextProtocol.Prompt] = try reader.nodes("prompts")
        let nextCursor: String? = try reader.string(ifPresent: "nextCursor")
        let cache = try reader.cache()
        self.init(prompts: prompts, nextCursor: nextCursor, cache: cache, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.result(meta)
        try writer.nodes("prompts", prompts)
        writer.string("nextCursor", nextCursor)
        writer.cache(cache)
        return writer.value(keeping: other)
    }
}
