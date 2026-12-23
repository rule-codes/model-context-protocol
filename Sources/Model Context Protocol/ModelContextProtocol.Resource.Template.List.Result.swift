public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Resource.Template.List {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var resourceTemplates: [ModelContextProtocol.Resource.Template]
        public var nextCursor: String?
        public var cache: ModelContextProtocol.Cache
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            resourceTemplates: [ModelContextProtocol.Resource.Template],
            nextCursor: String? = nil,
            cache: ModelContextProtocol.Cache = ModelContextProtocol.Cache(),
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.resourceTemplates = resourceTemplates
            self.nextCursor = nextCursor
            self.cache = cache
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Resource.Template.List.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let resourceTemplates: [ModelContextProtocol.Resource.Template] = try reader.nodes("resourceTemplates")
        let nextCursor: String? = try reader.string(ifPresent: "nextCursor")
        let cache = try reader.cache()
        self.init(resourceTemplates: resourceTemplates, nextCursor: nextCursor, cache: cache, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.result(meta)
        try writer.nodes("resourceTemplates", resourceTemplates)
        writer.string("nextCursor", nextCursor)
        writer.cache(cache)
        return writer.value(keeping: other)
    }
}
