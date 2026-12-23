public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Resource {
    @frozen public struct Read: ModelContextProtocol.Request {
        public var uri: String
        public var retry: ModelContextProtocol.Input.Retry?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            uri: String,
            retry: ModelContextProtocol.Input.Retry? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.uri = uri
            self.retry = retry
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Resource.Read {
    public typealias Answer = ModelContextProtocol.Input.Reply<ModelContextProtocol.Resource.Read.Result>

    public static let method = ModelContextProtocol.Method.resourcesRead
}

extension ModelContextProtocol.Resource.Read {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uri: String = try reader.string("uri")
        let retry: ModelContextProtocol.Input.Retry? = try reader.retry()
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(uri: uri, retry: retry, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("uri", uri)
        try writer.retry(retry)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
