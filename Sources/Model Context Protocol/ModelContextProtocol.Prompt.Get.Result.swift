public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Prompt.Get {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var description: String?
        public var messages: [ModelContextProtocol.Prompt.Message]
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            description: String? = nil,
            messages: [ModelContextProtocol.Prompt.Message],
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.description = description
            self.messages = messages
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Prompt.Get.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let description: String? = try reader.string(ifPresent: "description")
        let messages: [ModelContextProtocol.Prompt.Message] = try reader.nodes("messages")
        self.init(description: description, messages: messages, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.result(meta)
        writer.string("description", description)
        try writer.nodes("messages", messages)
        return writer.value(keeping: other)
    }
}
