#if HTTP
    import Async_Promise
    import Byte
    import Cardinal
    import HTTP_Server
    import IETF_RFC_9110
    import JSON
    import Lock
    import Model_Context_Protocol_Server
    import Model_Context_Protocol_Server_HTTP
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing
    import WHATWG_HTML
    import WHATWG_HTML_Server_Sent_Events

    @Suite(.hang)
    struct `ModelContextProtocol.Server.HTTP.Sessions Tests` {

        typealias Event = WHATWG.HTML.Event.Stream.Event

        struct Reply {
            let status: IETF.RFC.`9110`.Status
            let headers: IETF.RFC.`9110`.Message.Headers
            let events: Events?
            let text: String

            func field(_ name: String) -> String? { headers[IETF.RFC.`9110`.Field.Name(unchecked: name)].first?.text }

            func json() throws -> JSON { try JSON.parse(text) }
        }

        final class Events {
            var iterator: HTTP_Server::HTTP.Server.Answer.Chunks.AsyncIterator
            var parser = WHATWG.HTML.Event.Stream.Parser()

            init(_ chunks: HTTP_Server::HTTP.Server.Answer.Chunks) { iterator = chunks.makeAsyncIterator() }

            func next() async -> Event? {
                do throws(HTTP_Server::HTTP.Server.Answer.Chunks.Error) {
                    while let chunk = try await iterator.next(isolation: nil) {
                        if let event = parser.parse(chunk.map(\.bitPattern)).first { return event }
                    }
                } catch {
                    Issue.record(error)
                }
                return nil
            }

            func message() async throws -> JSON { try JSON.parse(try #require(await next()?.data)) }
        }

        struct Client {
            let http: ModelContextProtocol.Server.HTTP
            var fields: [(String, String)] = [("Accept", "application/json, text/event-stream")]

            func send(
                _ method: IETF.RFC.`9110`.Method = .post,
                _ body: String = "",
                _ more: [(String, String)] = []
            ) async -> Reply {
                let request = IETF.RFC.`9110`.Message.Request<[Byte]>(
                    method: method,
                    target: .origin(path: ["mcp"], query: nil),
                    headers: IETF.RFC.`9110`.Message.Headers(
                        (fields + more).map {
                            IETF.RFC.`9110`.Field(name: IETF.RFC.`9110`.Field.Name(unchecked: $0.0), value: IETF.RFC.`9110`.Field.Value(unchecked: $0.1))
                        }
                    ),
                    content: [Byte](utf8: body)
                )
                switch await http.answer(to: request) {
                case .whole(let response):
                    return Reply(
                        status: response.status,
                        headers: response.headers,
                        events: nil,
                        text: String(decoding: response.content ?? [], as: UTF8.self)
                    )

                case .streamed(let response):
                    return Reply(status: response.status, headers: response.headers, events: response.content.map(Events.init), text: "")
                }
            }
        }

        static func hello(_ version: ModelContextProtocol.Version) -> String {
            #"{"jsonrpc":"2.0","id":0,"method":"initialize","params":{"protocolVersion":"\#(version)","capabilities":{"roots":{}},"clientInfo":{"name":"c","version":"1"}}}"#
        }

        static func http(
            _ instance: ModelContextProtocol.Server.Instance,
            limit: Cardinal = 8,
            retained: Cardinal = 256
        ) -> ModelContextProtocol.Server.HTTP {
            let names = Counter()
            return ModelContextProtocol.Server.HTTP(
                instance,
                sessions: ModelContextProtocol.Server.HTTP.Sessions(
                    limit: limit,
                    retained: retained,
                    owner: { $0.headers[.authorization].first?.text },
                    unguessable: { "session-\(names.next())" }
                )
            )
        }

        static func session(
            _ http: ModelContextProtocol.Server.HTTP,
            _ version: ModelContextProtocol.Version = .`2025-11-25`
        ) async throws -> Client {
            var client = Client(http: http)
            let reply = await client.send(.post, hello(version))
            #expect(reply.status == .ok)
            #expect(String(try reply.json().result.protocolVersion) == version.rawValue)
            client.fields.append(("Mcp-Session-Id", try #require(reply.field("Mcp-Session-Id"))))
            client.fields.append(("MCP-Protocol-Version", version.rawValue))
            #expect(await client.send(.post, #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#).status == .accepted)
            return client
        }

        static func instance(_ tools: [ModelContextProtocol.Server.Tool] = []) -> ModelContextProtocol.Server.Instance {
            ModelContextProtocol.Server.Instance(ModelContextProtocol.Server(name: "http", version: "1", tools: tools))
        }

        static func tool(
            _ name: String,
            _ answer: @escaping ModelContextProtocol.Server.Tool.Answer
        ) -> ModelContextProtocol.Server.Tool {
            ModelContextProtocol.Server.Tool(
                definition: ModelContextProtocol.Tool(name: name, inputSchema: .object(["type": .string("object")])),
                answer: answer
            )
        }

        static func call(_ id: Int, _ name: String) -> String {
            #"{"jsonrpc":"2.0","id":\#(id),"method":"tools/call","params":{"name":"\#(name)","_meta":{"progressToken":\#(id)}}}"#
        }

        static let roots = tool("roots") { _, context throws(JSONRPC.Error) in
            ModelContextProtocol.Tool.Call.Result(value: .object([("root", .string(try await context.roots()[0].uri.value))]))
        }

        @Test(arguments: [ModelContextProtocol.Version.`2025-03-26`, .`2025-06-18`, .`2025-11-25`])
        func `a call in a session streams its question, hears the answer and ends`(version: ModelContextProtocol.Version) async throws {
            let client = try await Self.session(Self.http(Self.instance([Self.roots])), version)
            let reply = await client.send(.post, Self.call(1, "roots"))
            #expect(reply.field("Content-Type") == "text/event-stream")
            #expect(reply.field("X-Accel-Buffering") == "no")
            #expect(reply.field("Cache-Control") == "no-store")
            let events = try #require(reply.events)
            if version == .`2025-11-25` {
                let primer = try #require(await events.next())
                #expect(primer.data?.isEmpty == true)
                #expect(primer.id != nil)
            }
            let question = try await events.message()
            #expect(String(question.method) == "roots/list")
            let answer = await client.send(.post, #"{"jsonrpc":"2.0","id":\#(question.id.serialize()),"result":{"roots":[{"uri":"file:///a"}]}}"#)
            #expect(answer.status == .accepted)
            let result = try await events.message()
            #expect(Int(result.id) == 1)
            #expect(await events.next() == nil)
        }

        @Test
        func `a session is needed, known, its owner's alone, and gone when it is ended`() async throws {
            let http = Self.http(Self.instance())
            let ping = #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#
            #expect(await Client(http: http).send(.post, ping).status == .badRequest)
            #expect(await Client(http: http).send(.post, ping, [("Mcp-Session-Id", "none")]).status == .notFound)
            let client = try await Self.session(http)
            #expect(try await client.send(.post, ping).json().result.isObject)
            #expect(await client.send(.post, ping, [("Authorization", "Bearer other")]).status == .notFound)
            #expect(await client.send(.delete).status == .noContent)
            #expect(await client.send(.post, ping).status == .notFound)
            #expect(await client.send(.get).status == .notFound)
            #expect(await client.send(.delete).status == .notFound)
        }

        @Test
        func `the session used longest ago makes room for a new one`() async throws {
            let http = Self.http(Self.instance(), limit: 2)
            let ping = #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#
            let one = try await Self.session(http)
            let two = try await Self.session(http)
            #expect(await one.send(.post, ping).status == .ok)
            let three = try await Self.session(http)
            #expect(await one.send(.post, ping).status == .ok)
            #expect(await two.send(.post, ping).status == .notFound)
            #expect(await three.send(.post, ping).status == .ok)
        }

        @Test
        func `two sessions at once hear of changes on their own streams`() async throws {
            let shared = Self.instance()
            let http = Self.http(shared)
            let one = try await Self.session(http)
            let two = try await Self.session(http)
            let first = try #require(await one.send(.get).events)
            let second = try #require(await two.send(.get).events)
            #expect(await one.send(.get).status == .conflict)
            shared.update { $0.tools.append(Self.roots) }
            #expect(String(try await first.message().method) == "notifications/tools/list_changed")
            #expect(String(try await second.message().method) == "notifications/tools/list_changed")
            let left = await one.send(.post, Self.call(1, "roots"))
            let right = await two.send(.post, Self.call(1, "roots"))
            _ = await left.events?.next()
            _ = await right.events?.next()
            let question = try await #require(right.events).message()
            _ = try await #require(left.events).message()
            _ = await two.send(.post, #"{"jsonrpc":"2.0","id":\#(question.id.serialize()),"result":{"roots":[{"uri":"file:///two"}]}}"#)
            #expect(String(try await #require(right.events).message().result.structuredContent.root) == "file:///two")
        }

        @Test
        func `a broken stream is taken up where it broke, with nothing lost or said twice`() async throws {
            let gate = Async.Gate()
            let tool = Self.tool("steps") { _, context in
                context.progress(1)
                await gate.wait()
                context.progress(2)
                return .failure("end")
            }
            let client = try await Self.session(Self.http(Self.instance([tool])))
            var events = await client.send(.post, Self.call(1, "steps")).events
            _ = await events?.next()
            let seen = try #require(await events?.next())
            #expect(Int(try JSON.parse(seen.data ?? "").params.progress) == 1)
            events = nil
            gate.open()
            let last = try #require(seen.id?.rawValue)
            let taken = try #require(await client.send(.get, "", [("Last-Event-ID", last)]).events)
            #expect(Int(try await taken.message().params.progress) == 2)
            #expect(Int(try await taken.message().id) == 1)
            #expect(await taken.next() == nil)
            let again = try #require(await client.send(.get, "", [("Last-Event-ID", last)]).events)
            #expect(Int(try await again.message().params.progress) == 2)
        }

        @Test(arguments: ["9-0", "1-99", "x", "-", "0-0"])
        func `an event that was never sent is no place to go on from`(last: String) async throws {
            let client = try await Self.session(Self.http(Self.instance()))
            #expect(await client.send(.get, "", [("Last-Event-ID", last)]).status == .badRequest)
        }

        @Test
        func `what is no longer kept is not taken up as if nothing were lost`() async throws {
            let gate = Async.Gate()
            let over = Async.Gate()
            let tool = Self.tool("many") { _, context in
                await gate.wait()
                for step in 1...20 { context.progress(Double(step)) }
                over.open()
                return .failure("end")
            }
            let shared = Self.instance([tool])
            let client = try await Self.session(Self.http(shared, retained: 4))
            var events = await client.send(.post, Self.call(1, "many")).events
            let primer = try #require(await events?.next()?.id?.rawValue)
            events = nil
            gate.open()
            await over.wait()
            #expect(await client.send(.get, "", [("Last-Event-ID", primer)]).status == .badRequest)
        }

        @Test
        func `an end of the server ends the open streams`() async throws {
            let shared = Self.instance()
            let client = try await Self.session(Self.http(shared))
            let events = try #require(await client.send(.get).events)
            #expect(await client.send(.delete).status == .noContent)
            #expect(await events.next() == nil)
        }

        @Test
        func `the end of a session ends the streams of its calls`() async throws {
            let gate = Async.Gate()
            defer { gate.open() }
            let tool = Self.tool("wait") { _, context in
                context.progress(1)
                await gate.wait()
                return .failure("end")
            }
            let client = try await Self.session(Self.http(Self.instance([tool])))
            let events = try #require(await client.send(.post, Self.call(1, "wait")).events)
            _ = await events.next()
            #expect(Int(try await events.message().params.progress) == 1)
            #expect(await client.send(.delete).status == .noContent)
            #expect(await events.next() == nil)
        }

        @Test
        func `a batch whose session ends under it is not answered`() async throws {
            let started = Async.Gate()
            let gate = Async.Gate()
            defer { gate.open() }
            let tool = Self.tool("wait") { _, _ in
                started.open()
                await gate.wait()
                return .failure("end")
            }
            var client = try await Self.session(Self.http(Self.instance([tool])), .`2025-03-26`)
            client.fields[0].1 = "application/json"
            let plain = client
            async let reply = plain.send(.post, "[" + Self.call(1, "wait") + "]")
            await started.wait()
            #expect(await plain.send(.delete).status == .noContent)
            gate.open()
            let answer = await reply
            #expect(answer.status == .accepted)
            #expect(answer.text.isEmpty)
        }

        @Test
        func `of the calls that ended the last sixteen can be taken up`() async throws {
            let client = try await Self.session(Self.http(Self.instance([Self.tool("end") { _, _ in .failure("end") }])))
            for id in 1...18 {
                let events = try #require(await client.send(.post, Self.call(id, "end")).events)
                while await events.next() != nil {}
                if id == 5 { #expect(await client.send(.post, #"{"jsonrpc":"2.0","id":99,"method":"ping"}"#).status == .ok) }
            }
            _ = await client.send(.post, Self.call(19, "end")).events?.next()
            let streams = 22
            var taken: [Int] = []
            for name in 1...streams where await client.send(.get, "", [("Last-Event-ID", "\(name)-0")]).status == .ok { taken.append(name) }
            #expect(taken == [4, 5, 6] + Array(8...21))
        }

        @Test
        func `an initialize that cannot be read opens no session`() async throws {
            let http = Self.http(Self.instance())
            let unnamed = await Client(http: http).send(.post, #"{"jsonrpc":"2.0","method":"initialize"}"#)
            #expect(unnamed.status == .badRequest)
            #expect(unnamed.text.isEmpty)
            let bare = await Client(http: http).send(.post, #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}"#)
            #expect(bare.status == .badRequest)
            #expect(String(try bare.json().error.message) == "missing protocolVersion")
            #expect(bare.field("Mcp-Session-Id") == nil)
        }

        @Test
        func `in a session too a line that is no request is refused`() async throws {
            let client = try await Self.session(Self.http(Self.instance()))
            let reply = await client.send(.post, #"{"jsonrpc":"1.0","id":1,"method":"ping"}"#)
            #expect(reply.status == .badRequest)
            #expect(Int(try reply.json().error.code) == -32600)
        }

        @Test
        func `a server with sessions says which methods it takes`() async throws {
            let http = Self.http(Self.instance())
            let put = await Client(http: http).send(.put)
            #expect(put.status == .methodNotAllowed)
            #expect(put.field("Allow") == "GET, POST, DELETE")
            #expect(await Client(http: http, fields: [("Accept", "application/json")]).send(.get).status == .notAcceptable)
        }

        @Test
        func `a batch is answered whole or streamed`() async throws {
            let client = try await Self.session(Self.http(Self.instance()), .`2025-03-26`)
            let batch = #"[{"jsonrpc":"2.0","id":1,"method":"ping"},{"jsonrpc":"2.0","id":2,"method":"ping"}]"#
            let events = try #require(await client.send(.post, batch).events)
            #expect(try await events.message().array?.count == 2)
            var plain = client
            plain.fields[0].1 = "application/json"
            #expect(try await plain.send(.post, batch).json().array?.count == 2)
            let alone = Client(http: ModelContextProtocol.Server.HTTP(Self.instance()))
            #expect(try await alone.send(.post, batch, [("MCP-Protocol-Version", "2025-03-26")]).json().array?.count == 2)
        }
    }

    final class Counter: Sendable {
        // SAFETY: numbers are taken by synchronous code on any thread.
        private let last = Lock(0)

        func next() -> Int {
            last.withLock { last in
                last += 1
                return last
            }
        }
    }
#endif
