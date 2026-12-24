#if ClientProcess && !os(Windows)
    import Kernel
    import Model_Context_Protocol_Client
    import Synchronization
    import Thread_Event_Stream

    extension ModelContextProtocol.Client {
        final class Ends: Sendable {
            // SAFETY: a lock, because each end is handed once from the task that made it to the task that uses it. Each access is one take.
            private let reader: Mutex<Kernel.Descriptor.Reader?>
            // SAFETY: a lock, because each end is handed once from the task that made it to the task that uses it. Each access is one take.
            private let writer: Mutex<Kernel.Descriptor.Writer?>

            init(reader: consuming sending Kernel.Descriptor.Reader, writer: consuming sending Kernel.Descriptor.Writer) {
                self.reader = Mutex(reader)
                self.writer = Mutex(writer)
            }

        }
    }

    extension ModelContextProtocol.Client.Ends {
        func takeReader() -> Kernel.Descriptor.Reader? { reader.withLock { $0.take() } }

        func takeWriter() -> Kernel.Descriptor.Writer? { writer.withLock { $0.take() } }
    }
#endif
