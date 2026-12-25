public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Task {
    @frozen public struct Changed: ModelContextProtocol.Notification {
        public var task: ModelContextProtocol.Task

        public init(task: ModelContextProtocol.Task) {
            self.task = task
        }
    }
}

extension ModelContextProtocol.Task.Changed {
    public var meta: ModelContextProtocol.Meta? {
        get { task.meta }
        set { task.meta = newValue }
    }
}

extension ModelContextProtocol.Task.Changed {
    public static let method = ModelContextProtocol.Method.tasksStatus
}

extension ModelContextProtocol.Task.Changed {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        self.init(task: try ModelContextProtocol.Task(value, in: version))
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        try task.value(in: version)
    }
}
