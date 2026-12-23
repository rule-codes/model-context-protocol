public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling {
    @frozen public struct Outcome: ModelContextProtocol.Representable {
        public var toolUseID: String
        public var content: [ModelContextProtocol.Content]
        public var structuredContent: IETF.RFC.`8259`.Value?
        public var isError: Bool?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            toolUseID: String,
            content: [ModelContextProtocol.Content],
            structuredContent: IETF.RFC.`8259`.Value? = nil,
            isError: Bool? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.toolUseID = toolUseID
            self.content = content
            self.structuredContent = structuredContent
            self.isError = isError
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Sampling.Outcome {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-11-25`, "a tool result")
        try reader.constant("type", "tool_result")
        let toolUseID = try reader.string("toolUseId")
        let content: [ModelContextProtocol.Content] = try reader.nodes("content")
        let structuredContent = try reader.structuredContent()
        let isError = try reader.bool(ifPresent: "isError")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(
            toolUseID: toolUseID,
            content: content,
            structuredContent: structuredContent,
            isError: isError,
            meta: meta,
            other: reader.other
        )
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2025-11-25`, "a tool result")
        writer.string("type", "tool_result")
        writer.string("toolUseId", toolUseID)
        try writer.nodes("content", content)
        try writer.structuredContent(structuredContent)
        writer.bool("isError", isError)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
