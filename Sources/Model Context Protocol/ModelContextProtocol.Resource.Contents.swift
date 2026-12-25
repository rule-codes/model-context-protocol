public import IETF_RFC_3986
public import IETF_RFC_6838
public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol.Resource {
    @Memberwise
    @frozen public struct Contents: ModelContextProtocol.Representable {
        public var uri: IETF.RFC.`3986`.URI
        public var mimeType: IETF.RFC.`6838`.MediaType?
        public var body: ModelContextProtocol.Resource.Contents.Body
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Resource.Contents {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let uri = try reader.uri("uri")
        let mimeType = try reader.mediaType(ifPresent: "mimeType")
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
        writer.string("uri", uri.value)
        writer.string("mimeType", mimeType?.description)
        switch body {
        case .text(let text): writer.string("text", text)
        case .blob(let blob): writer.string("blob", blob)
        }
        if version >= .`2025-06-18` { try writer.node("_meta", meta) }
        return writer.value(keeping: other)
    }
}
