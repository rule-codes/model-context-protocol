package import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Server {
    package enum Outcome: Sendable {
        case answer(JSON_RPC::JSONRPC.Response)
        case refusal(JSON_RPC::JSONRPC.Response)
        case none
    }
}
