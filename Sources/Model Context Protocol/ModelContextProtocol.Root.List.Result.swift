public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Root.List {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var roots: [ModelContextProtocol.Root]
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            roots: [ModelContextProtocol.Root],
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.roots = roots
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Root.List.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let roots: [ModelContextProtocol.Root] = try reader.nodes("roots")
        self.init(roots: roots, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.result(meta)
        try writer.nodes("roots", roots)
        return writer.value(keeping: other)
    }
}
