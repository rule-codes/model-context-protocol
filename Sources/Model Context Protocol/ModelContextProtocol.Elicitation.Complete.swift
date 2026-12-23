public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Elicitation {
    @frozen public struct Complete: ModelContextProtocol.Notification {
        public var elicitationID: String
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            elicitationID: String,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.elicitationID = elicitationID
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Elicitation.Complete {
    public static let method = ModelContextProtocol.Method.elicitationComplete
}

extension ModelContextProtocol.Elicitation.Complete {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let elicitationID: String = try reader.string("elicitationId")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(elicitationID: elicitationID, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("elicitationId", elicitationID)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
