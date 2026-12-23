public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Input {
    @frozen public struct Required: ModelContextProtocol.Representable {
        public var requests: [String: ModelContextProtocol.Input.Request]?
        public var state: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            requests: [String: ModelContextProtocol.Input.Request]? = nil,
            state: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.requests = requests
            self.state = state
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Input.Required {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2026-07-28`, "an input-required result")
        try reader.constant("resultType", "input_required")
        let requests: [String: ModelContextProtocol.Input.Request]? = try reader.map(ifPresent: "inputRequests")
        let state = try reader.string(ifPresent: "requestState")
        guard requests != nil || state != nil else {
            throw ModelContextProtocol.Reader.invalid("missing inputRequests or requestState")
        }
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(requests: requests, state: state, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2026-07-28`, "an input-required result")
        guard requests != nil || state != nil else {
            throw ModelContextProtocol.Reader.invalid("missing inputRequests or requestState")
        }
        try writer.result(meta, type: "input_required")
        try writer.map("inputRequests", requests)
        writer.string("requestState", state)
        return writer.value(keeping: other)
    }
}
