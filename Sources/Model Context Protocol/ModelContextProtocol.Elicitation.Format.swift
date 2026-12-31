extension ModelContextProtocol.Elicitation {
    @frozen public enum Format: String, Hashable {
        case email
        case uri
        case date
        case dateTime = "date-time"
    }
}
