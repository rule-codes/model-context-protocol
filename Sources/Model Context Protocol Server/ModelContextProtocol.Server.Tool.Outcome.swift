extension ModelContextProtocol.Server.Tool {
    @frozen public enum Outcome: Hashable {
        case succeeded
        case failed
    }
}
