import IETF_RFC_3339
import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Server.Work {
    struct State {
        var task: ModelContextProtocol.Task
        var questions = 0
        var route: (id: JSON_RPC::JSONRPC.ID, send: @Sendable (String) -> Void)?
        var queued: [String] = []
    }
}

extension ModelContextProtocol.Server.Work.State {
    mutating func move(
        to status: ModelContextProtocol.Task.Status,
        at time: IETF.RFC.`3339`.DateTime?,
        message: String? = nil
    ) -> ModelContextProtocol.Task? {
        guard !task.status.isTerminal else { return nil }
        task.status = status
        task.statusMessage = message
        if let time { task.lastUpdatedAt = time }
        return task
    }
}
