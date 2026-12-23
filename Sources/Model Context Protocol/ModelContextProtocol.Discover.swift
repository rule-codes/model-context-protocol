public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Discover: ModelContextProtocol.Request {
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Discover {
    public typealias Answer = ModelContextProtocol.Discover.Result

    public static let method = ModelContextProtocol.Method.discover
}

extension ModelContextProtocol.Discover {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
