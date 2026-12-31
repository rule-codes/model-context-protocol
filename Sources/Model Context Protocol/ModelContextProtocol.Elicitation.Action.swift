extension ModelContextProtocol.Elicitation {
    @frozen public enum Action: String, Hashable {
        case accept
        case decline
        case cancel
    }
}
