extension ModelContextProtocol.Resource.Contents {
    @frozen public enum Body: Hashable, Sendable {
        case text(String)
        case blob(String)
    }
}
