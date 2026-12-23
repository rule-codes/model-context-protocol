public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Content {
    @frozen public struct Text: ModelContextProtocol.Representable {
        public var text: String
        public var annotations: ModelContextProtocol.Annotations?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            _ text: String,
            annotations: ModelContextProtocol.Annotations? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.text = text
            self.annotations = annotations
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Content.Text {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let text = try reader.string("text")
        let annotations: ModelContextProtocol.Annotations? = try reader.node(ifPresent: "annotations")
        let meta: ModelContextProtocol.Meta? = version >= .`2025-06-18` ? try reader.node(ifPresent: "_meta") : nil
        self.init(text, annotations: annotations, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("text", text)
        try writer.node("annotations", annotations)
        if version >= .`2025-06-18` { try writer.node("_meta", meta) }
        return writer.value(keeping: other)
    }
}
