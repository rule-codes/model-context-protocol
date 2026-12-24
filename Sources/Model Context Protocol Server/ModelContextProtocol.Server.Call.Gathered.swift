package import JSON_RPC
import Lock
import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server.Call {
    package static func start(
        _ calls: [Self],
        after refused: [JSON_RPC::JSONRPC.Response],
        _ done: @escaping @Sendable ([JSON_RPC::JSONRPC.Response]) -> Void
    ) {
        guard !calls.isEmpty else { return done(refused) }
        let gathered = Gathered(left: calls.count, responses: refused)
        for call in calls {
            call.start { response in
                if let responses = gathered.add(response) { done(responses) }
            }
        }
    }
}

extension ModelContextProtocol.Server.Call {
    final class Gathered: Sendable {
        // SAFETY: the calls of a batch end on any thread, in synchronous code; the count and the responses change together.
        private let state: Lock<(left: Int, responses: [JSON_RPC::JSONRPC.Response])>

        init(left: Int, responses: [JSON_RPC::JSONRPC.Response]) {
            state = Lock((left, responses))
        }
    }
}

extension ModelContextProtocol.Server.Call.Gathered {
    func add(_ response: JSON_RPC::JSONRPC.Response?) -> [JSON_RPC::JSONRPC.Response]? {
        state.withLock { state in
            state.left -= 1
            if let response { state.responses.append(response) }
            return state.left == 0 ? state.responses : nil
        }
    }
}
