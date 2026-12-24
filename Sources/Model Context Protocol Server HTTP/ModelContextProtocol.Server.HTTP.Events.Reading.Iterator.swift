#if HTTP
    import Byte
    import Model_Context_Protocol_Server
    import WHATWG_HTML
    import WHATWG_HTML_Server_Sent_Events

    extension ModelContextProtocol.Server.HTTP.Events.Reading {

        struct Iterator {
            let lease: Lease
            var index: Int
        }
    }

    extension ModelContextProtocol.Server.HTTP.Events.Reading.Iterator: AsyncIteratorProtocol {
        mutating func next() async -> [Byte]? { await next(isolation: nil) }

        mutating func next(isolation actor: isolated (any Actor)?) async -> [Byte]? {
            guard let entry = await lease.events.next(from: index, for: lease.reader) else { return nil }
            index = entry.index + 1
            let id = lease.events.name.map { "\($0)-\(entry.index)" }
            let event = WHATWG.HTML.Event.Stream.Event(data: entry.line, id: id.map { .init(stringLiteral: $0) })
            return event.bytes.map { Byte(bitPattern: $0) }
        }
    }
#endif
