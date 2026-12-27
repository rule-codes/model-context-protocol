public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public enum Content: ModelContextProtocol.Representable {
        case text(ModelContextProtocol.Content.Text)
        case image(ModelContextProtocol.Content.Media)
        case audio(ModelContextProtocol.Content.Media)
        case resourceLink(ModelContextProtocol.Resource)
        case resource(ModelContextProtocol.Content.Embedded)
    }
}

extension ModelContextProtocol.Content {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let type = try reader.string("type")
        let rest = IETF.RFC.`8259`.Value.object(reader.other)
        switch type {
        case "text":
            self = .text(try ModelContextProtocol.Content.Text(rest, in: version))

        case "image":
            self = .image(try ModelContextProtocol.Content.Media(rest, in: version))

        case "audio":
            try reader.require(.`2025-03-26`, "audio content")
            self = .audio(try ModelContextProtocol.Content.Media(rest, in: version))

        case "resource_link":
            try reader.require(.`2025-06-18`, "a resource link")
            self = .resourceLink(try ModelContextProtocol.Resource(rest, in: version))

        case "resource":
            self = .resource(try ModelContextProtocol.Content.Embedded(rest, in: version))

        default:
            throw ModelContextProtocol.Reader.invalid("unknown content type \(type)")
        }
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let type: String
        let body: IETF.RFC.`8259`.Value
        switch self {
        case .text(let text):
            (type, body) = ("text", try text.value(in: version))

        case .image(let image):
            (type, body) = ("image", try image.value(in: version))

        case .audio(let audio):
            try ModelContextProtocol.Writer(in: version).require(.`2025-03-26`, "audio content")
            (type, body) = ("audio", try audio.value(in: version))

        case .resourceLink(let resource):
            try ModelContextProtocol.Writer(in: version).require(.`2025-06-18`, "a resource link")
            (type, body) = ("resource_link", try resource.value(in: version))

        case .resource(let embedded):
            (type, body) = ("resource", try embedded.value(in: version))
        }
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("type", type)
        var other = IETF.RFC.`8259`.Object()
        if let object = body.object { other = object }
        return writer.value(keeping: other)
    }
}
