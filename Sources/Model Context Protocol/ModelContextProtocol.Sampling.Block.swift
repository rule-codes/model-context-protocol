public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling {
    @frozen public enum Block: ModelContextProtocol.Representable {
        case content(ModelContextProtocol.Content)
        case use(ModelContextProtocol.Sampling.Use)
        case outcome(ModelContextProtocol.Sampling.Outcome)
    }
}

extension ModelContextProtocol.Sampling.Block {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        switch value["type"]?.string {
        case "tool_use":
            self = .use(try ModelContextProtocol.Sampling.Use(value, in: version))

        case "tool_result":
            self = .outcome(try ModelContextProtocol.Sampling.Outcome(value, in: version))

        case "text", "image", "audio":
            self = .content(try ModelContextProtocol.Content(value, in: version))

        default:
            throw ModelContextProtocol.Reader.invalid("unknown content type")
        }
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        switch self {
        case .content(let content):
            switch content {
            case .text, .image, .audio: return try content.value(in: version)
            case .resourceLink, .resource: throw ModelContextProtocol.Reader.invalid("a resource cannot be sampled")
            }

        case .use(let use):
            return try use.value(in: version)

        case .outcome(let outcome):
            return try outcome.value(in: version)
        }
    }
}
