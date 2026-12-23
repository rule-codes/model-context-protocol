public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Tool {
    @frozen public struct Call: ModelContextProtocol.Request {
        public var name: String
        public var arguments: IETF.RFC.`8259`.Object?
        public var task: ModelContextProtocol.Task.Metadata?
        public var retry: ModelContextProtocol.Input.Retry?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            name: String,
            arguments: IETF.RFC.`8259`.Object? = nil,
            task: ModelContextProtocol.Task.Metadata? = nil,
            retry: ModelContextProtocol.Input.Retry? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.name = name
            self.arguments = arguments
            self.task = task
            self.retry = retry
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Tool.Call {
    public typealias Answer = ModelContextProtocol.Input.Reply<ModelContextProtocol.Tool.Call.Result>

    public static let method = ModelContextProtocol.Method.toolsCall
}

extension ModelContextProtocol.Tool.Call {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let name: String = try reader.string("name")
        let arguments: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "arguments")
        let task: ModelContextProtocol.Task.Metadata? = try reader.node(ifPresent: "task")
        let retry: ModelContextProtocol.Input.Retry? = try reader.retry()
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(name: name, arguments: arguments, task: task, retry: retry, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("name", name)
        writer.object("arguments", arguments)
        try writer.node("task", task)
        try writer.retry(retry)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
