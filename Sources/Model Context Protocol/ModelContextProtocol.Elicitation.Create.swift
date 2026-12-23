public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Elicitation {
    @frozen public struct Create: ModelContextProtocol.Request {
        public var message: String
        public var mode: ModelContextProtocol.Elicitation.Create.Mode
        public var task: ModelContextProtocol.Task.Metadata?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            message: String,
            mode: ModelContextProtocol.Elicitation.Create.Mode,
            task: ModelContextProtocol.Task.Metadata? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.message = message
            self.mode = mode
            self.task = task
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Elicitation.Create {
    public typealias Answer = ModelContextProtocol.Input.Reply<ModelContextProtocol.Elicitation.Create.Result>
    public static let method = ModelContextProtocol.Method.elicitationCreate
}

extension ModelContextProtocol.Elicitation.Create {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-06-18`, "elicitation")
        let message = try reader.string("message")
        let name: String? = version >= .`2025-11-25` ? try reader.string(ifPresent: "mode") : nil
        let mode: ModelContextProtocol.Elicitation.Create.Mode
        switch name {
        case .none, "form":
            mode = .form(try reader.node("requestedSchema"), isNamed: name != nil)

        case "url":
            let id = version == .`2025-11-25` ? try reader.string("elicitationId") : nil
            mode = .url(try reader.string("url"), elicitationID: id)

        default:
            throw ModelContextProtocol.Reader.invalid("unknown mode")
        }
        let task: ModelContextProtocol.Task.Metadata? =
            version == .`2025-11-25` ? try reader.node(ifPresent: "task") : nil
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(message: message, mode: mode, task: task, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2025-06-18`, "elicitation")
        writer.string("message", message)
        switch mode {
        case .form(let schema, let isNamed):
            if version >= .`2025-11-25`, isNamed { writer.string("mode", "form") }
            try writer.node("requestedSchema", schema)

        case .url(let url, let id):
            try writer.require(.`2025-11-25`, "elicitation at a URL")
            writer.string("mode", "url")
            writer.string("url", url)
            if version == .`2025-11-25` {
                guard let id else { throw ModelContextProtocol.Reader.invalid("missing elicitationId") }
                writer.string("elicitationId", id)
            }
        }
        if version == .`2025-11-25` { try writer.node("task", task) }
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
