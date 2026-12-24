import Model_Context_Protocol

extension ModelContextProtocol.Server.Exchange {
    enum Phase {
        case open
        case finished
        case cancelled
    }
}
