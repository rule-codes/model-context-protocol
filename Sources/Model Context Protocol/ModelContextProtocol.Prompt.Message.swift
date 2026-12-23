public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Prompt {
    @frozen public struct Message: ModelContextProtocol.Representable {
        public var role: ModelContextProtocol.Role
        public var content: ModelContextProtocol.Content
        public var other: IETF.RFC.`8259`.Object

        public init(
            role: ModelContextProtocol.Role,
            content: ModelContextProtocol.Content,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.role = role
            self.content = content
            self.other = other
        }
    }
}

extension ModelContextProtocol.Prompt.Message {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let role: ModelContextProtocol.Role = try reader.required("role") { $0.string.flatMap(ModelContextProtocol.Role.init(rawValue:)) }
        let content: ModelContextProtocol.Content = try reader.node("content")
        self.init(role: role, content: content, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("role", role)
        try writer.node("content", content)
        return writer.value(keeping: other)
    }
}
