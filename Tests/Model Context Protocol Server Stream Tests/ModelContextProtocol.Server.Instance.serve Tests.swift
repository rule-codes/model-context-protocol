import IETF_RFC_3986

#if Stream
    import Byte
    import Cardinal
    import Iterator
    import JSON
    import Model_Context_Protocol_Server
    @testable import Model_Context_Protocol_Server_Stream
    import Stream
    import Stream_Test_Support
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    #if !os(Windows)
        @_spi(Syscall) import Kernel
        import Kernel_Event
        import Thread_Event
        import Thread_Event_Stream
    #endif

    @Suite(.hang)
    struct `ModelContextProtocol.Server.Instance.serve Tests` {

        static let shared = ModelContextProtocol.Server.Instance(
            ModelContextProtocol.Server(
                name: "lines",
                version: "1",
                tools: [
                    ModelContextProtocol.Server.Tool(
                        definition: ModelContextProtocol.Tool(name: "root", inputSchema: .object(["type": .string("object")])),
                        answer: { _, context throws(JSONRPC.Error) in
                            ModelContextProtocol.Tool.Call.Result(value: .object([("root", .string(try await context.roots()[0].uri.value))]))
                        }
                    )
                ]
            )
        )

        static let hello =
            #"{"jsonrpc":"2.0","id":"hello","method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{"roots":{}},"clientInfo":{"name":"c","version":"1"}}}"#

        static func lines<Reader: Stream.Reader & ~Copyable>(_ reader: consuming Reader) async throws -> [JSON] where Reader.End == Void {
            var messages = Stream.Messages(
                reader,
                Stream.Lines<String, Never> { line in String(decoding: line.indices.map { line[$0].bitPattern }, as: UTF8.self) },
                limit: 65_536
            )
            var lines: [JSON] = []
            while let line = try await messages.next() { lines.append(try JSON.parse(line.get())) }
            await messages.surrender().close()
            return lines
        }

        @Test
        func `each line is a message, and what was asked before the end is answered`() async throws {
            let ends = Stream.Memory.pair(capacity: 65_536)
            let text = [Self.hello, "", #"{"jsonrpc":"2.0","id":1,"method":"ping"}"# + "\r", "{", #"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#]
            try await ends.first.writer.finish([Byte](utf8: text.joined(separator: "\n")).span, ())
            try await Self.shared.serve(ends.second)
            let answers = try await Self.lines(ends.first.reader)
            #expect(answers.count == 4)
            #expect(String(answers[0].id) == "hello")
            #expect(answers.contains { Int($0.id) == 1 && $0.result.isObject })
            #expect(answers.contains { $0.id.isNull && Int($0.error.code) == -32700 })
            #expect(answers.contains { Int($0.id) == 2 && $0.result.tools.array?.count == 1 })
        }

        @Test
        func `a question that no one can answer any more ends its call`() async throws {
            let ends = Stream.Memory.pair(capacity: 65_536)
            let text = [Self.hello, #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"root"}}"#]
            try await ends.first.writer.finish([Byte](utf8: text.joined(separator: "\n")).span, ())
            try await Self.shared.serve(ends.second)
            let last = try #require(try await Self.lines(ends.first.reader).last)
            #expect(Int(last.id) == 1)
            #expect(last.error.isObject)
        }

        @Test
        func `a listener is let go when the client closes its end`() async throws {
            let ends = Stream.Memory.pair(capacity: 65_536)
            try await ends.first.writer.finish(
                [Byte](
                    utf8:
                        #"{"jsonrpc":"2.0","id":1,"method":"subscriptions/listen","params":{"notifications":{"toolsListChanged":true},"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}"#
                ).span,
                ()
            )
            try await Self.shared.serve(ends.second)
            let answers = try await Self.lines(ends.first.reader)
            #expect(String(answers[0].method) == "notifications/subscriptions/acknowledged")
            #expect(Int(answers.last?.id ?? .null) == 1)
        }

        static func serves(_ client: consuming Stream.Memory.Duplex, longest: Cardinal) async -> Bool {
            do {
                try await shared.serve(client, longest: longest)
                return true
            } catch {
                return false
            }
        }

        @Test
        func `a client that is cut off, or sends a line without end, is an error`() async throws {
            let cut = Stream.Memory.pair(capacity: 65_536)
            await cut.first.writer.close()
            #expect(await !Self.serves(cut.second, longest: 10))
            let long = Stream.Memory.pair(capacity: 65_536)
            try await long.first.writer.finish([Byte](utf8: Swift.String(repeating: "x", count: 100)).span, ())
            #expect(await !Self.serves(long.second, longest: 10))
        }

        @Test
        func `where a line may hold nothing, no line is read and the client is let go`() async throws {
            let ends = Stream.Memory.pair(capacity: 65_536)
            try await ends.first.writer.finish([Byte](utf8: Self.hello + "\n").span, ())
            #expect(await !Self.serves(ends.second, longest: 0))
            #expect(try await Self.lines(ends.first.reader).isEmpty)
        }

        @Test
        func `a client that no longer reads is let go`() async throws {
            let ends = Stream.Memory.pair(capacity: 65_536)
            try await ends.first.writer.finish([Byte](utf8: Self.hello + "\n").span, ())
            await ends.first.reader.close()
            #expect(await Self.serves(ends.second, longest: 65_536))
        }

        @Test
        func `a client that no longer reads stops its calls`() async throws {
            let tool = ModelContextProtocol.Server.Tool(definition: ModelContextProtocol.Tool(name: "wait", inputSchema: .object([:]))) { _, _ in
                for await _ in AsyncStream<Void>.makeStream().stream {}
                return .failure("stopped")
            }
            let ends = Stream.Memory.pair(capacity: 65_536)
            let text = [Self.hello, #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"wait"}}"#]
            try await ends.first.writer.finish([Byte](utf8: text.joined(separator: "\n")).span, ())
            await ends.first.reader.close()
            try await ModelContextProtocol.Server.Instance(ModelContextProtocol.Server(name: "calls", version: "1", tools: [tool])).serve(ends.second)
        }

        final class Closed: Sendable {
            // SAFETY: a lock, because a reader is closed by the task that reads and seen by the test. Each access is one read or one write.
            private let isClosed = Mutex(false)

            var value: Bool { isClosed.withLock { $0 } }

            func close() { isClosed.withLock { $0 = true } }
        }

        struct Watched: Stream.Reader, ~Copyable {
            struct Broken: Swift.Error {}

            let closed: Closed
            let isBroken: Bool

            mutating func read(into output: inout OutputSpan<Byte>) async throws(Broken) -> Void? {
                if isBroken { throw Broken() }
                return ()
            }

            consuming func close() async { closed.close() }
        }

        struct Patient: Stream.Reader, ~Copyable {
            let started: AsyncStream<Void>.Continuation

            mutating func read(into output: inout OutputSpan<Byte>) async throws(Never) -> Void? {
                started.yield()
                for await _ in AsyncStream<Void>.makeStream().stream {}
                return ()
            }

            consuming func close() async {}
        }

        @Test
        func `a server that is given up lets its client go`() async throws {
            let started = AsyncStream.makeStream(of: Void.self)
            let serving = _Concurrency::Task {
                let ends = Stream.Memory.pair(capacity: 64)
                try await Self.shared.serve(Stream.Duplex(reader: Patient(started: started.continuation), writer: ends.second.writer))
            }
            for await _ in started.stream { break }
            serving.cancel()
            try await serving.value
        }

        @Test(arguments: [(false, 0 as Cardinal), (false, 9), (true, 9)])
        func `the reader is closed however the reading ends`(isBroken: Bool, longest: Cardinal) async {
            let closed = Closed()
            let ends = Stream.Memory.pair(capacity: 64)
            do {
                try await Self.shared.serve(Stream.Duplex(reader: Watched(closed: closed, isBroken: isBroken), writer: ends.second.writer), longest: longest)
                #expect(!isBroken && longest > .zero)
            } catch {
                #expect(isBroken || longest == .zero)
            }
            #expect(closed.value)
            let kept = Closed()
            await ModelContextProtocol.Server.Instance.Kept(Watched(closed: kept, isBroken: false)).close()
            #expect(kept.value)
        }

        @Test
        func `a reader that was taken out is closed by who took it`() async throws {
            let ends = Stream.Memory.pair(capacity: 64)
            try await ends.first.writer.finish([Byte](utf8: "[1]\n").span, ())
            var kept = ModelContextProtocol.Server.Instance.Kept(ends.second.reader)
            let taken = kept.take()
            await kept.close()
            guard let taken else {
                Issue.record("nothing was kept")
                return
            }
            #expect(try await Self.lines(taken).count == 1)
        }

        @Test
        func `a reader that is kept reads and closes as itself`() async throws {
            let ends = Stream.Memory.pair(capacity: 64)
            try await ends.first.writer.finish([Byte](utf8: "[1]\n").span, ())
            #expect(try await Self.lines(ModelContextProtocol.Server.Instance.Kept(ends.second.reader)).count == 1)
        }

        #if !os(Windows)
            static func standard() async throws -> Stream.Duplex<Kernel.Descriptor.Reader, Kernel.Descriptor.Writer> {
                let asked = try Kernel.Pipe.pipe()
                let told = try Kernel.Pipe.pipe()
                try Kernel.Descriptor.Duplicate.duplicate(fd: asked.read._rawValue, toFd: 0)
                try Kernel.Descriptor.Duplicate.duplicate(fd: told.write._rawValue, toFd: 1)
                let events = try Kernel.Event.Actor.shared()
                let writer = try await Kernel.Descriptor.Writer(asked.underlying.second, on: events)
                let reader = try await Kernel.Descriptor.Reader(told.underlying.first, on: events)
                return Stream.Duplex(reader: reader, writer: writer)
            }

            @Test
            func `a program serves its client over standard input and output`() async {
                await #expect(processExitsWith: .success) {
                    let client = try await Self.standard()
                    try await client.writer.finish([Byte](utf8: Self.hello + "\n").span, ())
                    try await Self.shared.serve()
                    let answers = try await Self.lines(client.reader)
                    #expect(answers.map { String($0.id) } == ["hello"])
                }
            }
        #endif
    }
#endif
