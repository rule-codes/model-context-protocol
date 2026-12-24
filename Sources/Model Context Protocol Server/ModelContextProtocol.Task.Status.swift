import Model_Context_Protocol

extension ModelContextProtocol.Task.Status {
    var isTerminal: Bool {
        switch self {
        case .completed, .failed, .cancelled: true
        case .working, .inputRequired: false
        }
    }
}
