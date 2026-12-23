public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Capabilities {
    @frozen public struct Server: ModelContextProtocol.Representable {
        public var experimental: IETF.RFC.`8259`.Object?
        public var logging: IETF.RFC.`8259`.Object?
        public var completions: IETF.RFC.`8259`.Object?
        public var prompts: ModelContextProtocol.Capabilities.Prompts?
        public var resources: ModelContextProtocol.Capabilities.Resources?
        public var tools: ModelContextProtocol.Capabilities.Tools?
        public var tasks: IETF.RFC.`8259`.Object?
        public var extensions: IETF.RFC.`8259`.Object?
        public var other: IETF.RFC.`8259`.Object

        public init(
            experimental: IETF.RFC.`8259`.Object? = nil,
            logging: IETF.RFC.`8259`.Object? = nil,
            completions: IETF.RFC.`8259`.Object? = nil,
            prompts: ModelContextProtocol.Capabilities.Prompts? = nil,
            resources: ModelContextProtocol.Capabilities.Resources? = nil,
            tools: ModelContextProtocol.Capabilities.Tools? = nil,
            tasks: IETF.RFC.`8259`.Object? = nil,
            extensions: IETF.RFC.`8259`.Object? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.experimental = experimental
            self.logging = logging
            self.completions = completions
            self.prompts = prompts
            self.resources = resources
            self.tools = tools
            self.tasks = tasks
            self.extensions = extensions
            self.other = other
        }
    }
}

extension ModelContextProtocol.Capabilities.Server {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let experimental: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "experimental")
        let logging: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "logging")
        let completions: IETF.RFC.`8259`.Object? = version >= .`2025-03-26` ? try reader.object(ifPresent: "completions") : nil
        let prompts: ModelContextProtocol.Capabilities.Prompts? = try reader.node(ifPresent: "prompts")
        let resources: ModelContextProtocol.Capabilities.Resources? = try reader.node(ifPresent: "resources")
        let tools: ModelContextProtocol.Capabilities.Tools? = try reader.node(ifPresent: "tools")
        let tasks: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "tasks")
        let extensions: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "extensions")
        self.init(
            experimental: experimental,
            logging: logging,
            completions: completions,
            prompts: prompts,
            resources: resources,
            tools: tools,
            tasks: tasks,
            extensions: extensions,
            other: reader.other
        )
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.object("experimental", experimental)
        writer.object("logging", logging)
        if version >= .`2025-03-26` { writer.object("completions", completions) }
        try writer.node("prompts", prompts)
        try writer.node("resources", resources)
        try writer.node("tools", tools)
        writer.object("tasks", tasks)
        writer.object("extensions", extensions)
        return writer.value(keeping: other)
    }
}
