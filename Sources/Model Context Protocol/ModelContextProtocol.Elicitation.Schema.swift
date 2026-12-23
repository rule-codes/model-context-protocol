public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Elicitation {
    @frozen public struct Schema: ModelContextProtocol.Representable {
        public var properties: [String: ModelContextProtocol.Elicitation.Property]
        public var required: [String]?
        public var other: IETF.RFC.`8259`.Object

        public init(
            properties: [String: ModelContextProtocol.Elicitation.Property],
            required: [String]? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.properties = properties
            self.required = required
            self.other = other
        }
    }
}

extension ModelContextProtocol.Elicitation.Schema {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.constant("type", "object")
        guard
            let properties: [String: ModelContextProtocol.Elicitation.Property] = try reader.map(
                ifPresent: "properties"
            )
        else { throw ModelContextProtocol.Reader.invalid("missing properties") }
        let required = try reader.strings(ifPresent: "required")
        self.init(properties: properties, required: required, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("type", "object")
        try writer.map("properties", properties)
        writer.strings("required", required)
        return writer.value(keeping: other)
    }
}
