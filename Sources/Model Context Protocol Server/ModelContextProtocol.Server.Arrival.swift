package import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Server {
    package enum Arrival: Sendable {
        case nothing
        case refused(JSON_RPC::JSONRPC.Response)
        case answered(JSON_RPC::JSONRPC.Response)
        case called(Call)
        case batch([Call], refused: [JSON_RPC::JSONRPC.Response])
    }
}
