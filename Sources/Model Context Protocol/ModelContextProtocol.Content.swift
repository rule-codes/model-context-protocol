public import IETF_RFC_8259

extension ModelContextProtocol {
    @frozen public enum Content: Sendable, Hashable {
        case text(String)
    }
}

extension ModelContextProtocol.Content {
    public var value: IETF.RFC.`8259`.Value {
        switch self {
        case .text(let text): .object(IETF.RFC.`8259`.Object([("type", "text"), ("text", .string(text))]))
        }
    }
}
