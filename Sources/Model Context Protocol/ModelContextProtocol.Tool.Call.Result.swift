public import IETF_RFC_8259

extension ModelContextProtocol.Tool.Call {
    @frozen public struct Result: Sendable, Hashable {
        public var content: [ModelContextProtocol.Content]
        public var structuredContent: IETF.RFC.`8259`.Value?
        public var isError: Bool

        public init(
            content: [ModelContextProtocol.Content],
            structuredContent: IETF.RFC.`8259`.Value? = nil,
            isError: Bool = false
        ) {
            self.content = content
            self.structuredContent = structuredContent
            self.isError = isError
        }
    }
}

extension ModelContextProtocol.Tool.Call.Result {
    public var value: IETF.RFC.`8259`.Value {
        var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        members.reserveCapacity(3)
        members.append(("content", .array(IETF.RFC.`8259`.Array(content.map(\.value)))))
        if let structuredContent { members.append(("structuredContent", structuredContent)) }
        members.append(("isError", .bool(isError)))
        return .object(IETF.RFC.`8259`.Object(members))
    }
}
