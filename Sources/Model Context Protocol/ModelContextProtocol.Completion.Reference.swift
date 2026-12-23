public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Completion {
    @frozen public enum Reference: ModelContextProtocol.Representable {
        case prompt(name: String, title: String?)
        case resource(uri: String)
    }
}

extension ModelContextProtocol.Completion.Reference {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        switch try reader.string("type") {
        case "ref/prompt":
            let name = try reader.string("name")
            self = .prompt(name: name, title: version >= .`2025-06-18` ? try reader.string(ifPresent: "title") : nil)

        case "ref/resource":
            self = .resource(uri: try reader.string("uri"))

        default:
            throw ModelContextProtocol.Reader.invalid("unknown reference type")
        }
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        switch self {
        case .prompt(let name, let title):
            writer.string("type", "ref/prompt")
            writer.string("name", name)
            if version >= .`2025-06-18` { writer.string("title", title) }

        case .resource(let uri):
            writer.string("type", "ref/resource")
            writer.string("uri", uri)
        }
        return writer.value(keeping: IETF.RFC.`8259`.Object())
    }
}
