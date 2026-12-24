import IETF_RFC_8259
public import JSON
public import Model_Context_Protocol

extension ModelContextProtocol.Server.Context {
    public func progress(_ progress: Double, of total: Double? = nil, message: String? = nil) {
        guard let exchange, let token = meta?.progressToken, exchange.advance(to: progress) else { return }
        exchange.notify(
            ModelContextProtocol.Progress(token: token, progress: progress, total: total, message: message)
        )
    }

    public func log(_ level: ModelContextProtocol.Logging.Level, _ data: JSON, logger: String? = nil) {
        guard let exchange, exchange.logs(level) else { return }
        exchange.notify(
            ModelContextProtocol.Logging.Message(level: level, logger: logger, data: IETF.RFC.`8259`.Value(data))
        )
    }

    public func complete(elicitation id: String) {
        exchange?.notify(ModelContextProtocol.Elicitation.Complete(elicitationID: id))
    }
}
