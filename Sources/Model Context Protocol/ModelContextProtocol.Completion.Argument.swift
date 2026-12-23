public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Completion {
    @frozen public struct Argument: ModelContextProtocol.Representable {
        public var name: String
        public var value: String
        public var other: IETF.RFC.`8259`.Object

        public init(
            name: String,
            value: String,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.name = name
            self.value = value
            self.other = other
        }
    }
}

extension ModelContextProtocol.Completion.Argument {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let name: String = try reader.string("name")
        let value: String = try reader.string("value")
        self.init(name: name, value: value, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("name", name)
        writer.string("value", value)
        return writer.value(keeping: other)
    }
}
