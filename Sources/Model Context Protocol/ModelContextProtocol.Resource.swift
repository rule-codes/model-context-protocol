public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Resource: ModelContextProtocol.Representable {
        public var uri: String
        public var name: String
        public var title: String?
        public var description: String?
        public var mimeType: String?
        public var annotations: ModelContextProtocol.Annotations?
        public var size: Int?
        public var icons: [ModelContextProtocol.Icon]?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            uri: String,
            name: String,
            title: String? = nil,
            description: String? = nil,
            mimeType: String? = nil,
            annotations: ModelContextProtocol.Annotations? = nil,
            size: Int? = nil,
            icons: [ModelContextProtocol.Icon]? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.uri = uri
            self.name = name
            self.title = title
            self.description = description
            self.mimeType = mimeType
            self.annotations = annotations
            self.size = size
            self.icons = icons
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Resource {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uri = try reader.string("uri")
        let name = try reader.string("name")
        self.init(uri: uri, name: name)
        description = try reader.string(ifPresent: "description")
        mimeType = try reader.string(ifPresent: "mimeType")
        annotations = try reader.node(ifPresent: "annotations")
        size = try reader.int(ifPresent: "size")
        if version >= .`2025-06-18` {
            title = try reader.string(ifPresent: "title")
            meta = try reader.node(ifPresent: "_meta")
        }
        if version >= .`2025-11-25` { icons = try reader.nodes(ifPresent: "icons") }
        other = reader.other
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("uri", uri)
        writer.string("name", name)
        writer.string("description", description)
        writer.string("mimeType", mimeType)
        try writer.node("annotations", annotations)
        writer.int("size", size)
        if version >= .`2025-06-18` {
            writer.string("title", title)
            try writer.node("_meta", meta)
        }
        if version >= .`2025-11-25` { try writer.nodes("icons", icons) }
        return writer.value(keeping: other)
    }
}
