public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Task: ModelContextProtocol.Representable {
        public var id: String
        public var status: ModelContextProtocol.Task.Status
        public var statusMessage: String?
        public var createdAt: String
        public var lastUpdatedAt: String
        public var milliseconds: Int?
        public var pollIntervalMilliseconds: Int?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            id: String,
            status: ModelContextProtocol.Task.Status,
            statusMessage: String? = nil,
            createdAt: String,
            lastUpdatedAt: String,
            milliseconds: Int? = nil,
            pollIntervalMilliseconds: Int? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.id = id
            self.status = status
            self.statusMessage = statusMessage
            self.createdAt = createdAt
            self.lastUpdatedAt = lastUpdatedAt
            self.milliseconds = milliseconds
            self.pollIntervalMilliseconds = pollIntervalMilliseconds
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Task {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(only: .`2025-11-25`, "a task")
        let id = try reader.string("taskId")
        let status = try reader.required("status") { $0.string.flatMap(ModelContextProtocol.Task.Status.init(rawValue:)) }
        let statusMessage = try reader.string(ifPresent: "statusMessage")
        let createdAt = try reader.string("createdAt")
        let lastUpdatedAt = try reader.string("lastUpdatedAt")
        let ttl = try reader.required("ttl") { $0.isNull || $0.number?.int != nil ? $0 : nil }
        let poll = try reader.int(ifPresent: "pollInterval")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(
            id: id,
            status: status,
            statusMessage: statusMessage,
            createdAt: createdAt,
            lastUpdatedAt: lastUpdatedAt,
            milliseconds: ttl.number?.int,
            pollIntervalMilliseconds: poll,
            meta: meta,
            other: reader.other
        )
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(only: .`2025-11-25`, "a task")
        writer.string("taskId", id)
        writer.string("status", status.rawValue)
        writer.string("statusMessage", statusMessage)
        writer.string("createdAt", createdAt)
        writer.string("lastUpdatedAt", lastUpdatedAt)
        if let milliseconds { writer.int("ttl", milliseconds) } else { writer.put("ttl", .null) }
        writer.int("pollInterval", pollIntervalMilliseconds)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
