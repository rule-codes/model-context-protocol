#if HTTP
    import Byte
    import Model_Context_Protocol_Server
    import WHATWG_HTML
    import WHATWG_HTML_Server_Sent_Events

    extension ModelContextProtocol.Server.HTTP.Events.Reading {
        final class Lease: Sendable {
            let events: ModelContextProtocol.Server.HTTP.Events
            let reader: Int
            private let whenGone: @Sendable () -> Void

            init(events: ModelContextProtocol.Server.HTTP.Events, reader: Int, whenGone: @escaping @Sendable () -> Void) {
                self.events = events
                self.reader = reader
                self.whenGone = whenGone
            }

            deinit {
                events.leave(reader)
                whenGone()
            }
        }
    }
#endif
