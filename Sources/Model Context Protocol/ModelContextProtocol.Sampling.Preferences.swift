public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol.Sampling {
    @Memberwise
    @frozen public struct Preferences: ModelContextProtocol.Representable {
        public var hints: [ModelContextProtocol.Sampling.Hint]?
        public var costPriority: Double?
        public var speedPriority: Double?
        public var intelligencePriority: Double?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Sampling.Preferences {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let hints: [ModelContextProtocol.Sampling.Hint]? = try reader.nodes(ifPresent: "hints")
        let costPriority: Double? = try reader.double(ifPresent: "costPriority")
        let speedPriority: Double? = try reader.double(ifPresent: "speedPriority")
        let intelligencePriority: Double? = try reader.double(ifPresent: "intelligencePriority")
        self.init(hints: hints, costPriority: costPriority, speedPriority: speedPriority, intelligencePriority: intelligencePriority, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.nodes("hints", hints)
        writer.double("costPriority", costPriority)
        writer.double("speedPriority", speedPriority)
        writer.double("intelligencePriority", intelligencePriority)
        return writer.value(keeping: other)
    }
}
