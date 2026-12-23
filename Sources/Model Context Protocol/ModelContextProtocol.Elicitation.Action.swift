extension ModelContextProtocol.Elicitation {
    @frozen public enum Action: String, Hashable, Sendable {
        case accept
        case decline
        case cancel
    }
}
