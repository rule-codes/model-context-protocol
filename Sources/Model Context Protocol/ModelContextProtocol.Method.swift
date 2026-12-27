extension ModelContextProtocol {
    @frozen public struct Method: RawRepresentable, Hashable, Sendable {
        public var rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

extension ModelContextProtocol.Method: CustomStringConvertible {
    public var description: String { rawValue }
}

extension ModelContextProtocol.Method {
    public static let initialize = Self(rawValue: "initialize")
    public static let initialized = Self(rawValue: "notifications/initialized")
    public static let ping = Self(rawValue: "ping")
    public static let discover = Self(rawValue: "server/discover")
    public static let toolsList = Self(rawValue: "tools/list")
    public static let toolsCall = Self(rawValue: "tools/call")
    public static let toolsListChanged = Self(rawValue: "notifications/tools/list_changed")
    public static let resourcesList = Self(rawValue: "resources/list")
    public static let resourceTemplatesList = Self(rawValue: "resources/templates/list")
    public static let resourcesRead = Self(rawValue: "resources/read")
    public static let resourcesSubscribe = Self(rawValue: "resources/subscribe")
    public static let resourcesUnsubscribe = Self(rawValue: "resources/unsubscribe")
    public static let resourcesUpdated = Self(rawValue: "notifications/resources/updated")
    public static let resourcesListChanged = Self(rawValue: "notifications/resources/list_changed")
    public static let subscriptionsListen = Self(rawValue: "subscriptions/listen")
    public static let subscriptionsAcknowledged = Self(rawValue: "notifications/subscriptions/acknowledged")
    public static let promptsList = Self(rawValue: "prompts/list")
    public static let promptsGet = Self(rawValue: "prompts/get")
    public static let promptsListChanged = Self(rawValue: "notifications/prompts/list_changed")
    public static let completionComplete = Self(rawValue: "completion/complete")
    public static let loggingSetLevel = Self(rawValue: "logging/setLevel")
    public static let loggingMessage = Self(rawValue: "notifications/message")
    public static let samplingCreateMessage = Self(rawValue: "sampling/createMessage")
    public static let elicitationCreate = Self(rawValue: "elicitation/create")
    public static let elicitationComplete = Self(rawValue: "notifications/elicitation/complete")
    public static let rootsList = Self(rawValue: "roots/list")
    public static let rootsListChanged = Self(rawValue: "notifications/roots/list_changed")
    public static let progress = Self(rawValue: "notifications/progress")
    public static let cancelled = Self(rawValue: "notifications/cancelled")
    public static let tasksGet = Self(rawValue: "tasks/get")
    public static let tasksResult = Self(rawValue: "tasks/result")
    public static let tasksList = Self(rawValue: "tasks/list")
    public static let tasksCancel = Self(rawValue: "tasks/cancel")
    public static let tasksStatus = Self(rawValue: "notifications/tasks/status")
}

extension ModelContextProtocol.Method {
    public var revisions: ClosedRange<ModelContextProtocol.Version>? {
        let first = ModelContextProtocol.Version.`2024-11-05`
        let last = ModelContextProtocol.Version.`2026-07-28`
        let handshake = ModelContextProtocol.Version.`2025-11-25`
        switch self {
        case .toolsList, .toolsCall, .toolsListChanged, .resourcesList, .resourceTemplatesList, .resourcesRead,
            .resourcesUpdated, .resourcesListChanged, .promptsList, .promptsGet, .promptsListChanged,
            .completionComplete, .loggingMessage, .progress, .cancelled:
            return Self.revisions(first, last)

        case .initialize, .initialized, .ping, .resourcesSubscribe, .resourcesUnsubscribe, .loggingSetLevel,
            .samplingCreateMessage, .rootsList, .rootsListChanged:
            return Self.revisions(first, handshake)

        case .elicitationCreate:
            return Self.revisions(.`2025-06-18`, handshake)

        case .elicitationComplete, .tasksGet, .tasksResult, .tasksList, .tasksCancel, .tasksStatus:
            return handshake...handshake

        case .discover, .subscriptionsListen, .subscriptionsAcknowledged:
            return last...last

        default:
            return nil
        }
    }

    static func revisions(
        _ first: ModelContextProtocol.Version,
        _ last: ModelContextProtocol.Version
    ) -> ClosedRange<ModelContextProtocol.Version>? {
        first <= last ? first...last : nil
    }
}
