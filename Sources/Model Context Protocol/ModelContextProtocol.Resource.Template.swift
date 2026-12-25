public import IETF_RFC_6838
public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol.Resource {
    @Memberwise
    @frozen public struct Template: ModelContextProtocol.Representable {
        public var uriTemplate: String
        public var name: String
        public var title: String?
        public var description: String?
        public var mimeType: IETF.RFC.`6838`.MediaType?
        public var annotations: ModelContextProtocol.Annotations?
        public var icons: [ModelContextProtocol.Icon]?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Resource.Template {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uriTemplate = try reader.string("uriTemplate")
        let name = try reader.string("name")
        self.init(uriTemplate: uriTemplate, name: name)
        description = try reader.string(ifPresent: "description")
        mimeType = try reader.mediaType(ifPresent: "mimeType")
        annotations = try reader.node(ifPresent: "annotations")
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
        writer.string("uriTemplate", uriTemplate)
        writer.string("name", name)
        writer.string("description", description)
        writer.string("mimeType", mimeType?.description)
        try writer.node("annotations", annotations)
        if version >= .`2025-06-18` {
            writer.string("title", title)
            try writer.node("_meta", meta)
        }
        if version >= .`2025-11-25` { try writer.nodes("icons", icons) }
        return writer.value(keeping: other)
    }
}
