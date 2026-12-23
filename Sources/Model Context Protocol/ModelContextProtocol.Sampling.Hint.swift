public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling {
    @frozen public struct Hint: ModelContextProtocol.Representable {
        public var name: String?
        public var other: IETF.RFC.`8259`.Object

        public init(
            name: String? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.name = name
            self.other = other
        }
    }
}

extension ModelContextProtocol.Sampling.Hint {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let name: String? = try reader.string(ifPresent: "name")
        self.init(name: name, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("name", name)
        return writer.value(keeping: other)
    }
}
