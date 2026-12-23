public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Prompt.List {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var prompts: [ModelContextProtocol.Prompt]
        public var nextCursor: String?
        public var cache: ModelContextProtocol.Cache
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            prompts: [ModelContextProtocol.Prompt],
            nextCursor: String? = nil,
            cache: ModelContextProtocol.Cache = ModelContextProtocol.Cache(),
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.prompts = prompts
            self.nextCursor = nextCursor
            self.cache = cache
            self.meta = meta
            self.other = other
        }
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
