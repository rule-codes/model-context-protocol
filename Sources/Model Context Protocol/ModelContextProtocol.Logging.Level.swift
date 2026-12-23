extension ModelContextProtocol.Logging {
    @frozen public enum Level: String, ModelContextProtocol.Representable {
        case debug
        case info
        case notice
        case warning
        case error
        case critical
        case alert
        case emergency
    }
}
