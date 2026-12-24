#if ClientAuthorization && ClientHTTP
    import Synchronization

    final class Log<Element: Sendable>: Sendable {
        // SAFETY: a lock, because elements come from the tasks under test and a test reads from its own. Each access is one append or one copy.
        private let elements = Mutex<[Element]>([])
    }

    extension Log {
        var all: [Element] { elements.withLock { $0 } }

        func append(_ element: Element) { elements.withLock { $0.append(element) } }
    }
#endif
