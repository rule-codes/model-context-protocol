public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Capabilities {
    @frozen public struct Prompts: ModelContextProtocol.Representable {
        public var listChanged: Bool?
        public var other: IETF.RFC.`8259`.Object

        public init(
            listChanged: Bool? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.listChanged = listChanged
            self.other = other
        }
    }
}

extension ModelContextProtocol.Capabilities.Prompts {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let listChanged: Bool? = try reader.bool(ifPresent: "listChanged")
        self.init(listChanged: listChanged, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.bool("listChanged", listChanged)
        return writer.value(keeping: other)
    }
}
