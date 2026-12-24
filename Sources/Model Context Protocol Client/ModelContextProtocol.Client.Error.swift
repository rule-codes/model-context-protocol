public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    // UNFROZEN: a list of failure kinds that will grow.
    public enum Error: Swift::Error, Hashable {
        case refused(JSON_RPC::JSONRPC.Error)
        case malformed(JSON_RPC::JSONRPC.Error)
        case question(JSON_RPC::JSONRPC.Error)
        case unanswered(JSON_RPC::JSONRPC.Error)
        case unasked(ModelContextProtocol.Input.Request)
        case unoffered(ModelContextProtocol.Method)
        case versions([ModelContextProtocol.Version])
        case task(ModelContextProtocol.Task.Created)
        case circle(String)
        case rounds
        case expired
        case cancelled
        case ended
        case unreachable
        case status(Int)
    }
}
