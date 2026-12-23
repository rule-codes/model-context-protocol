public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Progress: ModelContextProtocol.Notification {
        public var token: ModelContextProtocol.Progress.Token
        public var progress: Double
        public var total: Double?
        public var message: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            token: ModelContextProtocol.Progress.Token,
            progress: Double,
            total: Double? = nil,
            message: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.token = token
            self.progress = progress
            self.total = total
            self.message = message
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Progress {
    public static let method = ModelContextProtocol.Method.progress
}

extension ModelContextProtocol.Progress {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let token: ModelContextProtocol.Progress.Token = try reader.node("progressToken")
        let progress = try reader.required("progress") { $0.number?.double }
        self.init(token: token, progress: progress)
        total = try reader.double(ifPresent: "total")
        if version >= .`2025-03-26` { message = try reader.string(ifPresent: "message") }
        meta = try reader.node(ifPresent: "_meta")
        other = reader.other
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("progressToken", token)
        writer.double("progress", progress)
        writer.double("total", total)
        if version >= .`2025-03-26` { writer.string("message", message) }
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
