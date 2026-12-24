#if ClientHTTP
    import Model_Context_Protocol_Client
    import WHATWG_HTML_Server_Sent_Events

    extension ModelContextProtocol.Client {
        struct Reading {
            var last: String?
            var wait: Duration = .seconds(1)
            var isAnswered = false
            var isFruitful = false
        }
    }
#endif
