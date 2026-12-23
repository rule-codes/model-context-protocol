public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Tool.Call {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var content: [ModelContextProtocol.Content]
        public var structuredContent: IETF.RFC.`8259`.Value?
        public var isError: Bool?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            content: [ModelContextProtocol.Content],
            structuredContent: IETF.RFC.`8259`.Value? = nil,
            isError: Bool? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.content = content
            self.structuredContent = structuredContent
            self.isError = isError
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Tool.Call.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let content: [ModelContextProtocol.Content] = try reader.nodes("content")
        let structuredContent = version >= .`2025-06-18` ? try reader.structuredContent() : nil
        let isError = try reader.bool(ifPresent: "isError")
        self.init(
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
        try writer.result(meta)
        try writer.nodes("content", content)
        if version >= .`2025-06-18` { try writer.structuredContent(structuredContent) }
        writer.bool("isError", isError)
        return writer.value(keeping: other)
    }
}
