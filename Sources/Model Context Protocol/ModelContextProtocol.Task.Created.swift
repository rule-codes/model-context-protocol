public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Task {
    @frozen public struct Created: ModelContextProtocol.Representable {
        public var task: ModelContextProtocol.Task
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            task: ModelContextProtocol.Task,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.task = task
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Task.Created {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(only: .`2025-11-25`, "Created")
        let meta = try reader.result()
        let task: ModelContextProtocol.Task = try reader.node("task")
        self.init(task: task, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(only: .`2025-11-25`, "Created")
        try writer.result(meta)
        try writer.node("task", task)
        return writer.value(keeping: other)
    }
}
