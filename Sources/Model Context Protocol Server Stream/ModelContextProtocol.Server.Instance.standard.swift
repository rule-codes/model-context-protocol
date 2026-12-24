#if Stream && !os(Windows)
    @_spi(Syscall) public import Kernel
    import Kernel_Event
    import Model_Context_Protocol
    public import Model_Context_Protocol_Server
    public import Stream
    import Thread_Event
    public import Thread_Event_Stream

    extension ModelContextProtocol.Server.Instance {
        public func serve() async throws(Stream::Stream.Messages<Kernel.Descriptor.Reader, Stream::Stream.Lines<String, Never>>.Failure) {
            let ends: Stream::Stream.Duplex<Kernel.Descriptor.Reader, Kernel.Descriptor.Writer>
            do throws(Kernel.Event.Failure) {
                let events = try Kernel.Event.Actor.shared()
                let reader = try await Kernel.Descriptor.Reader(Kernel.Descriptor(_rawValue: 0), on: events)
                let writer = try await Kernel.Descriptor.Writer(Kernel.Descriptor(_rawValue: 1), on: events)
                ends = Stream::Stream.Duplex(reader: reader, writer: writer)
            } catch {
                throw .below(error)
            }
            try await serve(ends)
        }
    }
#endif
