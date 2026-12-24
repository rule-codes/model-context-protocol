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

extension ModelContextProtocol.Logging.Level: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.severity < rhs.severity }

    private var severity: Int {
        switch self {
        case .debug: 0
        case .info: 1
        case .notice: 2
        case .warning: 3
        case .error: 4
        case .critical: 5
        case .alert: 6
        case .emergency: 7
        }
    }
}
