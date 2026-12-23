public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Elicitation {
    @frozen public struct Option: ModelContextProtocol.Representable {
        public var value: String
        public var title: String

        public init(value: String, title: String) {
            self.value = value
            self.title = title
        }
    }
}

extension ModelContextProtocol.Elicitation.Option {
    public init(
        _ json: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(json, in: version)
        let value = try reader.string("const")
        let title = try reader.string("title")
        self.init(value: value, title: title)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("const", value)
        writer.string("title", title)
        return writer.value(keeping: IETF.RFC.`8259`.Object())
    }
}
