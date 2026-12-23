public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Task.List {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var tasks: [ModelContextProtocol.Task]
        public var nextCursor: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            tasks: [ModelContextProtocol.Task],
            nextCursor: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.tasks = tasks
            self.nextCursor = nextCursor
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Task.List.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(only: .`2025-11-25`, "Result")
        let meta = try reader.result()
        let tasks: [ModelContextProtocol.Task] = try reader.nodes("tasks")
        let nextCursor: String? = try reader.string(ifPresent: "nextCursor")
        self.init(tasks: tasks, nextCursor: nextCursor, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(only: .`2025-11-25`, "Result")
        try writer.result(meta)
        try writer.nodes("tasks", tasks)
        writer.string("nextCursor", nextCursor)
        return writer.value(keeping: other)
    }
}
