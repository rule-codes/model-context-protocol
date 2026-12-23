extension ModelContextProtocol.Task {
    @frozen public enum Status: String, Hashable, Sendable {
        case working
        case inputRequired = "input_required"
        case completed
        case failed
        case cancelled
    }
}
