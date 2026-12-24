#if HTTP
    import Async_Promise
    import JSON_RPC
    import Lock
    import Model_Context_Protocol_Server
    import Synchronization

    extension ModelContextProtocol.Server.HTTP.Events {

        enum First {
            case response(JSON_RPC::JSONRPC.Response?)
            case messages
        }
    }
#endif
