#if HTTP
    import Byte
    import IETF_RFC_9110
    import Lock
    import Model_Context_Protocol_Server
    import Synchronization

    extension ModelContextProtocol.Server.HTTP.Sessions {
        enum Missing: Swift.Error {
            case name
            case session
        }
    }

    extension ModelContextProtocol.Server.HTTP.Sessions.Missing {
        var status: IETF.RFC.`9110`.Status { self == .name ? .badRequest : .notFound }
    }
#endif
