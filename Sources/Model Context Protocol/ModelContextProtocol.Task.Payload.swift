public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Task {
    @frozen public struct Payload: ModelContextProtocol.Request {
        public var taskID: String
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            taskID: String,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.taskID = taskID
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Task.Payload {
    public typealias Answer = ModelContextProtocol.Empty

    public static let method = ModelContextProtocol.Method.tasksResult
}

extension ModelContextProtocol.Task.Payload {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let taskID: String = try reader.string("taskId")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(taskID: taskID, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("taskId", taskID)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
