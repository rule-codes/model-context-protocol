public import IETF_RFC_3986
public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Root: ModelContextProtocol.Representable {
        public var uri: IETF.RFC.`3986`.URI
        public var name: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            uri: IETF.RFC.`3986`.URI,
            name: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.uri = uri
            self.name = name
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Root {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uri = try reader.uri("uri")
        let name: String? = try reader.string(ifPresent: "name")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(uri: uri, name: name, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("uri", uri.value)
        writer.string("name", name)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
