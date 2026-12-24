import Model_Context_Protocol

extension ModelContextProtocol.Server.Exchange {
    struct State {
        var phase = Phase.open
        var progress: Double?
        var needed: [String: ModelContextProtocol.Input.Request] = [:]
        var counts: [ModelContextProtocol.Method: Int] = [:]
        var running: _Concurrency::Task<Void, Never>?
    }
}
