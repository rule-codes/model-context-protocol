import Async_Promise
import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Server.Connection {
    struct State {
        var version: ModelContextProtocol.Version?
        var client: ModelContextProtocol.Implementation?
        var capabilities = ModelContextProtocol.Capabilities.Client()
        var declared: ModelContextProtocol.Server.Offer?
        var level: ModelContextProtocol.Logging.Level?
        var subscriptions: Set<String> = []
        var running: [JSON_RPC::JSONRPC.ID: ModelContextProtocol.Server.Exchange] = [:]
        var listeners: [JSON_RPC::JSONRPC.ID: ModelContextProtocol.Server.Listener] = [:]
        var asked: [JSON_RPC::JSONRPC.ID: Async.Promise<Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>>] = [:]
        var questions = 0
        var works: [String: (work: ModelContextProtocol.Server.Work, exchange: ModelContextProtocol.Server.Exchange)] = [:]
        var order: [String] = []
        var isClosed = false
        var idle: Async.Gate?
    }
}
