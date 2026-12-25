public import IETF_RFC_6838
public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol.Content {
    @Memberwise
    @frozen public struct Media: ModelContextProtocol.Representable {
        public var data: String
        public var mimeType: IETF.RFC.`6838`.MediaType
        public var annotations: ModelContextProtocol.Annotations?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Content.Media {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let data = try reader.string("data")
        let mimeType = try reader.mediaType("mimeType")
        let annotations: ModelContextProtocol.Annotations? = try reader.node(ifPresent: "annotations")
        let meta: ModelContextProtocol.Meta? = version >= .`2025-06-18` ? try reader.node(ifPresent: "_meta") : nil
        self.init(data: data, mimeType: mimeType, annotations: annotations, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("data", data)
        writer.string("mimeType", mimeType.description)
        try writer.node("annotations", annotations)
        if version >= .`2025-06-18` { try writer.node("_meta", meta) }
        return writer.value(keeping: other)
    }
}
