public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Elicitation {
    @frozen public struct Required: ModelContextProtocol.Representable {
        public var elicitations: [ModelContextProtocol.Elicitation.Create]
        public var other: IETF.RFC.`8259`.Object

        public init(
            elicitations: [ModelContextProtocol.Elicitation.Create],
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.elicitations = elicitations
            self.other = other
        }
    }
}

extension ModelContextProtocol.Elicitation.Required {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-11-25`, "Required")
        let elicitations: [ModelContextProtocol.Elicitation.Create] = try reader.nodes("elicitations")
        self.init(elicitations: elicitations, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2025-11-25`, "Required")
        try writer.nodes("elicitations", elicitations)
        return writer.value(keeping: other)
    }
}
