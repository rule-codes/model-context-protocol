public import IETF_RFC_3986
public import IETF_RFC_6838
public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol {
    @Memberwise
    @frozen public struct Resource: ModelContextProtocol.Representable {
        public var uri: IETF.RFC.`3986`.URI
        public var name: String
        public var title: String?
        public var description: String?
        public var mimeType: IETF.RFC.`6838`.MediaType?
        public var annotations: ModelContextProtocol.Annotations?
        public var size: Int?
        public var icons: [ModelContextProtocol.Icon]?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Resource {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uri = try reader.uri("uri")
        let name = try reader.string("name")
        self.init(uri: uri, name: name)
        description = try reader.string(ifPresent: "description")
        mimeType = try reader.mediaType(ifPresent: "mimeType")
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
        writer.string("uri", uri.value)
        writer.string("name", name)
        writer.string("description", description)
        writer.string("mimeType", mimeType?.description)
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
