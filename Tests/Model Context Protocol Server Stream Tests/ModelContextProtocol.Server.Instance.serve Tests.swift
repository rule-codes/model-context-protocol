import IETF_RFC_3986

#if Stream
    import Byte
    import Cardinal
    import Iterator
    import JSON
    import Model_Context_Protocol_Server
    import Model_Context_Protocol_Server_Stream
    import Stream
    import Stream_Test_Support
    import Testing

    @Suite(.timeLimit(.minutes(1)))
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

        static func lines(_ reader: consuming Stream.Memory.Reader) async throws -> [JSON] {
            var messages = Stream.Messages(
                reader,
                Stream.Lines<String, Never> { line in String(decoding: line.indices.map { line[$0].bitPattern }, as: UTF8.self) },
                limit: 65_536
            )
            var lines: [JSON] = []
            while let line = try await messages.next() { lines.append(try JSON.parse(line.get())) }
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
    }
#endif
