extension ModelContextProtocol.Resource.Contents {
    @frozen public enum Body: Hashable {
        case text(String)
        case blob(String)
    }
}
