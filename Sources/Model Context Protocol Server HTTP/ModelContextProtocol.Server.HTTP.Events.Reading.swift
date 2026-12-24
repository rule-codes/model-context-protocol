#if HTTP
    import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.HTTP.Events {
        struct Reading: Sendable {
            let lease: Lease
            let start: Int
        }
    }

    extension ModelContextProtocol.Server.HTTP.Events.Reading: AsyncSequence {
        func makeAsyncIterator() -> Iterator { Iterator(lease: lease, index: start) }
    }
#endif
