import Lock
import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server.Instance {
    struct State {
        var server: ModelContextProtocol.Server
        var offer: ModelContextProtocol.Server.Offer
        var connections: [ObjectIdentifier: ModelContextProtocol.Server.Connection] = [:]
    }
}
