public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Content {
    @frozen public struct Media: ModelContextProtocol.Representable {
        public var data: String
        public var mimeType: String
        public var annotations: ModelContextProtocol.Annotations?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            data: String,
            mimeType: String,
            annotations: ModelContextProtocol.Annotations? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.data = data
            self.mimeType = mimeType
            self.annotations = annotations
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Content.Media {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let data = try reader.string("data")
        let mimeType = try reader.string("mimeType")
        let annotations: ModelContextProtocol.Annotations? = try reader.node(ifPresent: "annotations")
        let meta: ModelContextProtocol.Meta? = version >= .`2025-06-18` ? try reader.node(ifPresent: "_meta") : nil
        self.init(data: data, mimeType: mimeType, annotations: annotations, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("data", data)
        writer.string("mimeType", mimeType)
        try writer.node("annotations", annotations)
        if version >= .`2025-06-18` { try writer.node("_meta", meta) }
        return writer.value(keeping: other)
    }
}
