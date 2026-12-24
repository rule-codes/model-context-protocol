#if Stream
    import Byte
    import Model_Context_Protocol
    import Model_Context_Protocol_Server
    import Stream

    extension ModelContextProtocol.Server.Instance {
        struct Kept<Below: Stream::Stream.Reader & Sendable & ~Copyable>: ~Copyable, Sendable {
            private var below: Below?

            init(_ below: consuming Below) { self.below = .some(below) }
        }
    }

    extension ModelContextProtocol.Server.Instance.Kept: Stream::Stream.Reader where Below: ~Copyable {
        mutating func read(into output: inout OutputSpan<Byte>) async throws(Below.Failure) -> Below.End? {
            try await below?.read(into: &output)
        }

        consuming func close() async {
            guard let below else { return }
            await below.close()
        }
    }

    extension ModelContextProtocol.Server.Instance.Kept where Below: ~Copyable {

        mutating func take() -> Below? { below.take() }
    }
#endif
