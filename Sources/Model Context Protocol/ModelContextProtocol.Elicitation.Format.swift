extension ModelContextProtocol.Elicitation {
    @frozen public enum Format: String, Hashable, Sendable {
        case email
        case uri
        case date
        case dateTime = "date-time"
    }
}
