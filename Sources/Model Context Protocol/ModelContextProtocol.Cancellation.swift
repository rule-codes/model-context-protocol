public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Cancellation: ModelContextProtocol.Notification {
        public var requestID: JSON_RPC::JSONRPC.ID?
        public var reason: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            requestID: JSON_RPC::JSONRPC.ID? = nil,
            reason: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.requestID = requestID
            self.reason = reason
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Cancellation {
    public static let method = ModelContextProtocol.Method.cancelled
}

extension ModelContextProtocol.Cancellation {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        self.init()
        requestID = try reader.optional("requestId") { JSON_RPC::JSONRPC.ID($0) }
        if version != .`2025-11-25`, requestID == nil {
            throw ModelContextProtocol.Reader.invalid("missing requestId")
        }
        reason = try reader.string(ifPresent: "reason")
        meta = try reader.node(ifPresent: "_meta")
        other = reader.other
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        if version != .`2025-11-25`, requestID == nil {
            throw ModelContextProtocol.Reader.invalid("missing requestId")
        }
        var writer = ModelContextProtocol.Writer(in: version)
        writer.put("requestId", requestID?.value)
        writer.string("reason", reason)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
