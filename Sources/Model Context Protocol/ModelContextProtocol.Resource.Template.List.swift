public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Resource.Template {
    @frozen public struct List: ModelContextProtocol.Request {
        public var cursor: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            cursor: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.cursor = cursor
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Resource.Template.List {
    public typealias Answer = ModelContextProtocol.Resource.Template.List.Result

    public static let method = ModelContextProtocol.Method.resourceTemplatesList
}

extension ModelContextProtocol.Resource.Template.List {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let cursor: String? = try reader.string(ifPresent: "cursor")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(cursor: cursor, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("cursor", cursor)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
