public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Resource {
    @frozen public struct Unsubscribe: ModelContextProtocol.Request {
        public var uri: String
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            uri: String,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.uri = uri
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Resource.Unsubscribe {
    public typealias Answer = ModelContextProtocol.Empty

    public static let method = ModelContextProtocol.Method.resourcesUnsubscribe
}

extension ModelContextProtocol.Resource.Unsubscribe {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uri: String = try reader.string("uri")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(uri: uri, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("uri", uri)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
