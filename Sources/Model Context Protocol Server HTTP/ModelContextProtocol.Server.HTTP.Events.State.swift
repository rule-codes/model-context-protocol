#if HTTP
    import Async_Promise
    import JSON_RPC
    import Lock
    import Model_Context_Protocol_Server
    import Synchronization

    extension ModelContextProtocol.Server.HTTP.Events {
        struct State {
            var entries: [(index: Int, line: String)] = []
            var next = 0
            var delivered = 0
            var reader: Int?
            var readers = 0
            var isFinished = false
            var response: JSON_RPC::JSONRPC.Response?
            var gate = Async.Gate()
        }
    }

    extension ModelContextProtocol.Server.HTTP.Events.State {
        mutating func renew() -> Async.Gate {
            defer { gate = Async.Gate() }
            return gate
        }
    }
#endif
