public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Resource.Read {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var contents: [ModelContextProtocol.Resource.Contents]
        public var cache: ModelContextProtocol.Cache
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            contents: [ModelContextProtocol.Resource.Contents],
            cache: ModelContextProtocol.Cache = ModelContextProtocol.Cache(),
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.contents = contents
            self.cache = cache
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Resource.Read.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let contents: [ModelContextProtocol.Resource.Contents] = try reader.nodes("contents")
        let cache = try reader.cache()
        self.init(contents: contents, cache: cache, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.result(meta)
        try writer.nodes("contents", contents)
        writer.cache(cache)
        return writer.value(keeping: other)
    }
}
