public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Resource {
    @frozen public struct Contents: ModelContextProtocol.Representable {
        public var uri: String
        public var mimeType: String?
        public var body: ModelContextProtocol.Resource.Contents.Body
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            uri: String,
            mimeType: String? = nil,
            body: ModelContextProtocol.Resource.Contents.Body,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.uri = uri
            self.mimeType = mimeType
            self.body = body
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Resource.Contents {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uri = try reader.string("uri")
        let mimeType = try reader.string(ifPresent: "mimeType")
        let body: ModelContextProtocol.Resource.Contents.Body =
            if let text = try reader.string(ifPresent: "text") {
                .text(text)
            } else {
                .blob(try reader.string("blob"))
            }
        let meta: ModelContextProtocol.Meta? = version >= .`2025-06-18` ? try reader.node(ifPresent: "_meta") : nil
        self.init(uri: uri, mimeType: mimeType, body: body, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("uri", uri)
        writer.string("mimeType", mimeType)
        switch body {
        case .text(let text): writer.string("text", text)
        case .blob(let blob): writer.string("blob", blob)
        }
        if version >= .`2025-06-18` { try writer.node("_meta", meta) }
        return writer.value(keeping: other)
    }
}
