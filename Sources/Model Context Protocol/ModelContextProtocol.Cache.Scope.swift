extension ModelContextProtocol.Cache {
    @frozen public enum Scope: String, Hashable, Sendable {
        case `public`
        case `private`
    }
}
