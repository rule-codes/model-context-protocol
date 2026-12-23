public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling {
    @frozen public struct Choice: ModelContextProtocol.Representable {
        public var mode: ModelContextProtocol.Sampling.Choice.Mode?
        public var other: IETF.RFC.`8259`.Object

        public init(
            mode: ModelContextProtocol.Sampling.Choice.Mode? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.mode = mode
            self.other = other
        }
    }
}

extension ModelContextProtocol.Sampling.Choice {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-11-25`, "Choice")
        let mode: ModelContextProtocol.Sampling.Choice.Mode? = try reader.optional("mode") { $0.string.flatMap(ModelContextProtocol.Sampling.Choice.Mode.init(rawValue:)) }
        self.init(mode: mode, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2025-11-25`, "Choice")
        try writer.node("mode", mode)
        return writer.value(keeping: other)
    }
}
