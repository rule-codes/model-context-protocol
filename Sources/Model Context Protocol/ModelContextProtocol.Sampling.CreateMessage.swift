public import Cardinal
public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling {
    @frozen public struct CreateMessage: ModelContextProtocol.Request {
        public var messages: [ModelContextProtocol.Sampling.Message]
        public var modelPreferences: ModelContextProtocol.Sampling.Preferences?
        public var systemPrompt: String?
        public var includeContext: ModelContextProtocol.Sampling.Context?
        public var temperature: Double?
        public var maxTokens: Cardinal
        public var stopSequences: [String]?
        public var metadata: IETF.RFC.`8259`.Object?
        public var tools: [ModelContextProtocol.Tool]?
        public var toolChoice: ModelContextProtocol.Sampling.Choice?
        public var task: ModelContextProtocol.Task.Metadata?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            messages: [ModelContextProtocol.Sampling.Message],
            modelPreferences: ModelContextProtocol.Sampling.Preferences? = nil,
            systemPrompt: String? = nil,
            temperature: Double? = nil,
            maxTokens: Cardinal,
            stopSequences: [String]? = nil,
            metadata: IETF.RFC.`8259`.Object? = nil,
            tools: [ModelContextProtocol.Tool]? = nil,
            toolChoice: ModelContextProtocol.Sampling.Choice? = nil,
            task: ModelContextProtocol.Task.Metadata? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object(),
            includeContext: ModelContextProtocol.Sampling.Context? = nil
        ) {
            self.messages = messages
            self.modelPreferences = modelPreferences
            self.systemPrompt = systemPrompt
            self.includeContext = includeContext
            self.temperature = temperature
            self.maxTokens = maxTokens
            self.stopSequences = stopSequences
            self.metadata = metadata
            self.tools = tools
            self.toolChoice = toolChoice
            self.task = task
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Sampling.CreateMessage {
    public typealias Answer = ModelContextProtocol.Input.Reply<ModelContextProtocol.Sampling.CreateMessage.Result>

    public static let method = ModelContextProtocol.Method.samplingCreateMessage
}

extension ModelContextProtocol.Sampling.CreateMessage {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let messages: [ModelContextProtocol.Sampling.Message] = try reader.nodes("messages")
        let modelPreferences: ModelContextProtocol.Sampling.Preferences? = try reader.node(ifPresent: "modelPreferences")
        let systemPrompt: String? = try reader.string(ifPresent: "systemPrompt")
        let includeContext: ModelContextProtocol.Sampling.Context? = try reader.optional("includeContext") { $0.string.flatMap(ModelContextProtocol.Sampling.Context.init(rawValue:)) }
        let temperature: Double? = try reader.double(ifPresent: "temperature")
        let maxTokens: Cardinal = try reader.required("maxTokens", ModelContextProtocol.Reader.cardinal)
        let stopSequences: [String]? = try reader.strings(ifPresent: "stopSequences")
        let metadata: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "metadata")
        let tools: [ModelContextProtocol.Tool]? = version >= .`2025-11-25` ? try reader.nodes(ifPresent: "tools") : nil
        let toolChoice: ModelContextProtocol.Sampling.Choice? = version >= .`2025-11-25` ? try reader.node(ifPresent: "toolChoice") : nil
        let task: ModelContextProtocol.Task.Metadata? = try reader.node(ifPresent: "task")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(
            messages: messages,
            modelPreferences: modelPreferences,
            systemPrompt: systemPrompt,
            temperature: temperature,
            maxTokens: maxTokens,
            stopSequences: stopSequences,
            metadata: metadata,
            tools: tools,
            toolChoice: toolChoice,
            task: task,
            meta: meta,
            other: reader.other,
            includeContext: includeContext
        )
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.nodes("messages", messages)
        try writer.node("modelPreferences", modelPreferences)
        writer.string("systemPrompt", systemPrompt)
        try writer.node("includeContext", includeContext)
        writer.double("temperature", temperature)
        writer.cardinal("maxTokens", maxTokens)
        writer.strings("stopSequences", stopSequences)
        writer.object("metadata", metadata)
        if version >= .`2025-11-25` { try writer.nodes("tools", tools) }
        if version >= .`2025-11-25` { try writer.node("toolChoice", toolChoice) }
        try writer.node("task", task)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
