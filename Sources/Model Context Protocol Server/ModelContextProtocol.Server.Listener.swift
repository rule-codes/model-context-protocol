import Async_Promise
import IETF_RFC_3986
import JSON_RPC
import Lock
import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server {
    final class Listener: Sendable {
        let version: ModelContextProtocol.Version
        let meta: ModelContextProtocol.Meta
        let filter: ModelContextProtocol.Subscription.Filter
        let end = Async.Gate()

        private let send: @Sendable (String) -> Void

        // SAFETY: changes are told by synchronous code on any thread; what waits and whether it still waits change together.
        private let waiting = Lock<[String]?>([])

        init(
            id: JSON_RPC::JSONRPC.ID,
            filter: ModelContextProtocol.Subscription.Filter,
            version: ModelContextProtocol.Version,
            send: @escaping @Sendable (String) -> Void
        ) {
            self.version = version
            self.meta = ModelContextProtocol.Meta(subscriptionID: id)
            self.filter = filter
            self.send = send
        }
    }
}

extension ModelContextProtocol.Server.Listener {
    func tell(_ change: ModelContextProtocol.Server.Change) {
        let isWanted =
            switch change {
            case .tools: filter.toolsListChanged == true
            case .prompts: filter.promptsListChanged == true
            case .resources: filter.resourcesListChanged == true
            case .resource(let uri): filter.resourceSubscriptions?.contains(uri.value) == true
            }
        guard isWanted, let line = change.line(in: version, meta: meta) else { return }
        let isReady = waiting.withLock { waiting in
            waiting?.append(line)
            return waiting == nil
        }
        if isReady { send(line) }
    }

    func acknowledge() {
        let acknowledged = ModelContextProtocol.Subscription.Acknowledged(notifications: filter, meta: meta)
        if let line = ModelContextProtocol.Server.Connection.line(acknowledged, in: version) { send(line) }
        while let lines = next() {
            for line in lines { send(line) }
        }
    }

    private func next() -> [String]? {
        waiting.withLock { waiting in
            guard let lines = waiting, !lines.isEmpty else {
                waiting = nil
                return nil
            }
            waiting = []
            return lines
        }
    }
}
