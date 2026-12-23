extension ModelContextProtocol {
    @frozen public enum Role: String, ModelContextProtocol.Representable {
        case user
        case assistant
    }
}
