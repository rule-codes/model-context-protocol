import Lock
public import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server {
    public final class Instance: Sendable {
        // SAFETY: the server is read and changed by synchronous calls on any thread, so an actor cannot hold it; the server, its offer and its connections change together.
        private let state: Lock<State>

        public init(_ server: ModelContextProtocol.Server) {
            state = Lock(State(server: server, offer: Offer(server)))
        }
    }
}

extension ModelContextProtocol.Server.Instance {
    public var server: ModelContextProtocol.Server { state.withLock { $0.server } }

    public func update(_ change: (inout ModelContextProtocol.Server) -> Void) {
        let (changes, connections) = state.withLock { state in
            let old = state.server
            change(&state.server)
            state.offer = state.offer.union(ModelContextProtocol.Server.Offer(state.server))
            return (
                ModelContextProtocol.Server.Change.all(from: old, to: state.server),
                Swift.Array(state.connections.values)
            )
        }
        for connection in connections {
            for change in changes { connection.tell(change) }
        }
    }

    public func tell(_ updated: ModelContextProtocol.Resource.Updated) {
        for connection in connections { connection.tell(.resource(updated.uri)) }
    }

    public func close() {
        for connection in connections { connection.close() }
    }
}

extension ModelContextProtocol.Server.Instance {
    var offer: ModelContextProtocol.Server.Offer { state.withLock { $0.offer } }

    var connections: [ModelContextProtocol.Server.Connection] {
        state.withLock { Swift.Array($0.connections.values) }
    }

    func join(_ connection: ModelContextProtocol.Server.Connection) {
        state.withLock { $0.connections[ObjectIdentifier(connection)] = connection }
    }

    func leave(_ connection: ModelContextProtocol.Server.Connection) {
        state.withLock { $0.connections[ObjectIdentifier(connection)] = nil }
    }
}
