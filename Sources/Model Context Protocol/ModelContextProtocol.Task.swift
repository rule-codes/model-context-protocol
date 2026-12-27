public import IETF_RFC_3339
public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol {
    @Memberwise
    @frozen public struct Task: ModelContextProtocol.Representable {
        public var id: String
        public var status: ModelContextProtocol.Task.Status
        public var statusMessage: String?
        public var createdAt: IETF.RFC.`3339`.DateTime
        public var lastUpdatedAt: IETF.RFC.`3339`.DateTime
        public var timeToLive: Duration?
        public var pollInterval: Duration?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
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
        let createdAt = try reader.dateTime("createdAt")
        let lastUpdatedAt = try reader.dateTime("lastUpdatedAt")
        let ttl = try reader.required("ttl") { $0.isNull || $0.number?.int != nil ? $0 : .none }
        let pollInterval = try reader.duration(ifPresent: "pollInterval")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(
            id: id,
            status: status,
            statusMessage: statusMessage,
            createdAt: createdAt,
            lastUpdatedAt: lastUpdatedAt,
            timeToLive: ttl.number?.int.map { .milliseconds($0) },
            pollInterval: pollInterval,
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
        writer.string("createdAt", createdAt.description)
        writer.string("lastUpdatedAt", lastUpdatedAt.description)
        if let timeToLive { writer.duration("ttl", timeToLive) } else { writer.put("ttl", .null) }
        writer.duration("pollInterval", pollInterval)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
