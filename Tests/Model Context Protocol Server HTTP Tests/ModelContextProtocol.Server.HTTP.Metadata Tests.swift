#if HTTP
    import Async_Promise
    import IETF_RFC_9110
    import JSON
    import Model_Context_Protocol_Server
    @testable import Model_Context_Protocol_Server_HTTP
    import Standard_Library_Extensions_Test_Support
    import Testing
    import WHATWG_HTML_Server_Sent_Events

    @Suite(.hang)
    struct `ModelContextProtocol.Server.HTTP.Metadata Tests` {

        typealias Fixture = `ModelContextProtocol.Server.HTTP.Sessions Tests`

        static let schema: JSON = {
            do throws(JSON.Error) {
                return try JSON.parse(
                    #"{"type":"object","properties":{"region":{"type":"string","x-mcp-header":"Region"},"deep":{"type":"object","properties":{"count":{"type":"integer","x-mcp-header":"Count"},"dry":{"type":"boolean","x-mcp-header":"Dry"}}}}}"#
                )
            } catch {
                return .object([])
            }
        }()

        static let marked = ModelContextProtocol.Server.Tool(
            definition: ModelContextProtocol.Tool(name: "marked", inputSchema: schema.value)
        ) { _ in .failure("ran") }

        static func client(
            _ tools: [ModelContextProtocol.Server.Tool] = [marked]
        ) -> Fixture.Client { Fixture.Client(http: ModelContextProtocol.Server.HTTP(Fixture.instance(tools))) }

        static func body(_ method: String, _ members: String = "", capabilities: String = "{}", meta: String = "") -> String {
            #"{"jsonrpc":"2.0","id":1,"method":"\#(method)","params":{\#(members.isEmpty ? "" : members + ",")"_meta":{\#(meta)"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":\#(capabilities)}}}"#
        }

        static func fields(_ method: String, _ name: String? = nil) -> [(String, String)] {
            [("mcp-protocol-version", "2026-07-28"), ("MCP-METHOD", method)] + (name.map { [("Mcp-Name", $0)] } ?? [])
        }

        @Test
        func `a request that says all of itself is answered without a session`() async throws {
            let reply = await Self.client().send(.post, Self.body("tools/list"), Self.fields("tools/list"))
            #expect(reply.status == .ok)
            #expect(String(try reply.json().result.tools[0].name) == "marked")
            #expect(reply.field("Mcp-Session-Id") == nil)
        }

        static let wrong: [[(String, String)]] = [
            [("Mcp-Method", "tools/list")],
            [("MCP-Protocol-Version", "2026-07-28")],
            [("MCP-Protocol-Version", "2025-11-25"), ("Mcp-Method", "tools/list")],
            [("MCP-Protocol-Version", "2026-07-28"), ("Mcp-Method", "Tools/List")],
            [("MCP-Protocol-Version", "2026-07-28"), ("Mcp-Method", "tools/list"), ("Mcp-Method", "tools/list")],
        ]

        @Test(arguments: wrong)
        func `a field that is missing or says something else is refused`(fields: [(String, String)]) async throws {
            let reply = await Self.client().send(.post, Self.body("tools/list"), fields)
            #expect(reply.status == .badRequest)
            #expect(Int(try reply.json().error.code) == -32020)
            #expect(Int(try reply.json().id) == 1)
        }

        static let named: [(String, [(String, String)], Bool)] = [
            ("marked", [("Mcp-Param-Region", "us-west1"), ("Mcp-Param-Count", "42.0"), ("Mcp-Param-Dry", "true")], true),
            ("=?base64?bWFya2Vk?=", [("Mcp-Param-Region", "=?base64?dXMtd2VzdDE=?="), ("Mcp-Param-Count", "42"), ("Mcp-Param-Dry", "true")], true),
            ("other", [("Mcp-Param-Region", "us-west1"), ("Mcp-Param-Count", "42"), ("Mcp-Param-Dry", "true")], false),
            ("marked", [("Mcp-Param-Region", "us-west1"), ("Mcp-Param-Count", "42")], false),
            ("marked", [("Mcp-Param-Region", "us-west2"), ("Mcp-Param-Count", "42"), ("Mcp-Param-Dry", "true")], false),
            ("marked", [("Mcp-Param-Region", "us-west1"), ("Mcp-Param-Count", "x"), ("Mcp-Param-Dry", "true")], false),
            ("marked", [("Mcp-Param-Region", "=?base64?%%%?="), ("Mcp-Param-Count", "42"), ("Mcp-Param-Dry", "true")], false),
            ("marked", [("Mcp-Param-Region", "us-wést1"), ("Mcp-Param-Count", "42"), ("Mcp-Param-Dry", "true")], false),
        ]

        @Test(arguments: named)
        func `the name and the marked arguments must be the body's`(name: String, fields: [(String, String)], isRight: Bool) async throws {
            let body = Self.body("tools/call", #""name":"marked","arguments":{"region":"us-west1","deep":{"count":42,"dry":true}}"#)
            let reply = await Self.client().send(.post, body, Self.fields("tools/call", name) + fields)
            #expect(reply.status == (isRight ? .ok : .badRequest))
            #expect(isRight ? Bool(try reply.json().result.isError) == true : Int(try reply.json().error.code) == -32020)
        }

        @Test
        func `an argument that is not there has no field`() async throws {
            let body = Self.body("tools/call", #""name":"marked","arguments":{"region":null}"#)
            #expect(await Self.client().send(.post, body, Self.fields("tools/call", "marked")).status == .ok)
            let more = Self.fields("tools/call", "marked") + [("Mcp-Param-Region", "x")]
            #expect(await Self.client().send(.post, body, more).status == .badRequest)
        }

        @Test
        func `the status says what kind of refusal it is`() async throws {
            let roots = Self.client([Fixture.roots])
            let missing = await roots.send(.post, Self.body("tools/call", #""name":"roots""#), Self.fields("tools/call", "roots"))
            #expect(missing.status == .badRequest)
            #expect(Int(try missing.json().error.code) == -32021)
            let unknown = await roots.send(.post, Self.body("ping"), Self.fields("ping"))
            #expect(unknown.status == .notFound)
            #expect(Int(try unknown.json().error.code) == -32601)
            #expect(await roots.send(.post, Self.body("initialize"), Self.fields("initialize")).status == .notFound)
            let version = await roots.send(
                .post,
                Self.body("tools/list").replacing("2026-07-28", with: "2099-01-01"),
                [("MCP-Protocol-Version", "2099-01-01"), ("Mcp-Method", "tools/list")]
            )
            #expect(version.status == .badRequest)
            #expect(Int(try version.json().error.code) == -32022)
            let bare = await roots.send(.post, #"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#, Self.fields("tools/list"))
            #expect(bare.status == .badRequest)
            #expect(Int(try bare.json().error.code) == -32602)
            let old = await roots.send(.post, #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#, [("MCP-Protocol-Version", "1999-01-01")])
            #expect(old.status == .badRequest)
            #expect(await roots.send(.post, #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#, [("Accept", "image/png")]).status == .ok)
            #expect(await Fixture.Client(http: roots.http, fields: [("Accept", "image/png")]).send(.post, "{}").status == .notAcceptable)
            #expect(await roots.send(.get).status == .methodNotAllowed)
            #expect(await roots.send(.delete).status == .methodNotAllowed)
        }

        @Test
        func `an origin that no gate allows is refused`() async throws {
            let ping = #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#
            #expect(await Self.client().send(.post, ping, [("Origin", "http://localhost")]).status == .forbidden)
            #expect(await Self.client().send(.post, ping).status == .ok)
        }

        @Test
        func `what is said before the answer makes it a stream`() async throws {
            let tool = Fixture.tool("steps") { _, context in
                context.progress(1)
                return .failure("end")
            }
            let body = Self.body("tools/call", #""name":"steps""#, meta: #""progressToken":"p","#)
            let events = try #require(await Self.client([tool]).send(.post, body, Self.fields("tools/call", "steps")).events)
            #expect(Int(try await events.message().params.progress) == 1)
            let last = try #require(await events.next())
            #expect(last.id == nil)
            #expect(Int(try JSON.parse(last.data ?? "").id) == 1)
            #expect(await events.next() == nil)
        }

        @Test
        func `a client that closes the stream cancels its call`() async throws {
            let stopped = Async.Gate()
            let tool = Fixture.tool("wait") { _, context in
                context.progress(1)
                await withTaskCancellationHandler {
                    await stopped.wait()
                } onCancel: {
                    stopped.open()
                }
                return .failure("end")
            }
            let body = Self.body("tools/call", #""name":"wait""#, meta: #""progressToken":"p","#)
            var events = await Self.client([tool]).send(.post, body, Self.fields("tools/call", "wait")).events
            #expect(await events?.next() != nil)
            #expect(!stopped.isOpen)
            events = nil
            await stopped.wait()
        }

        @Test
        func `a listener's stream stays open until the server ends it`() async throws {
            let client = Self.client()
            let body = Self.body("subscriptions/listen", #""notifications":{"toolsListChanged":true}"#)
            let events = try #require(await client.send(.post, body, Self.fields("subscriptions/listen")).events)
            #expect(String(try await events.message().method) == "notifications/subscriptions/acknowledged")
            client.http.instance.update { $0.tools.removeAll() }
            #expect(String(try await events.message().method) == "notifications/tools/list_changed")
            client.http.instance.close()
            #expect(String(try await events.message().method) == "notifications/cancelled")
            #expect(Int(try await events.message().id) == 1)
            #expect(await events.next() == nil)
        }

        @Test(arguments: [
            (#"{"jsonrpc":"2.0","id":1,"params":{"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28"}}}"#, fields("x")),
            (body("tools/call"), fields("tools/call", "marked")),
            (body("prompts/get"), fields("prompts/get", "greet")),
            (body("resources/read"), fields("resources/read", "note://one")),
        ])
        func `a field that names what the body does not is refused`(body: String, fields: [(String, String)]) async throws {
            let reply = await Self.client().send(.post, body, fields)
            #expect(reply.status == .badRequest)
            #expect(Int(try reply.json().error.code) == -32020)
        }

        @Test
        func `a tool that is not there and an argument that is false pass their fields`() async throws {
            let unknown = await Self.client().send(.post, Self.body("tools/call", #""name":"none""#), Self.fields("tools/call", "none"))
            #expect(Int(try unknown.json().error.code) == -32602)
            let dry = Self.body("tools/call", #""name":"marked","arguments":{"deep":{"dry":false}}"#)
            #expect(await Self.client().send(.post, dry, Self.fields("tools/call", "marked") + [("Mcp-Param-Dry", "false")]).status == .ok)
            #expect(await Self.client().send(.post, dry, Self.fields("tools/call", "marked") + [("Mcp-Param-Dry", "true")]).status == .badRequest)
        }

        @Test
        func `a client may shake hands with a server that keeps no session`() async throws {
            let reply = await Self.client().send(.post, Fixture.hello(.`2025-11-25`))
            #expect(reply.status == .ok)
            #expect(String(try reply.json().result.protocolVersion) == "2025-11-25")
            #expect(reply.field("Mcp-Session-Id") == nil)
        }

        @Test
        func `each line is read once, by the reader that came last`() async throws {
            let events = ModelContextProtocol.Server.HTTP.Events(name: 1, retained: 1)
            let first = try #require(events.read())
            for line in ["a", "b", "c"] { events.append(line) }
            #expect(events.read() == nil)
            #expect(await events.next(from: first.start, for: first.lease.reader)?.line == "a")
            events.append("d")
            let second = try #require(events.read(after: 0))
            #expect(await events.next(from: 1, for: first.lease.reader) == nil)
            #expect(await events.next(from: second.start, for: second.lease.reader)?.line == "b")
            #expect(await events.next(from: 2, for: second.lease.reader)?.line == "c")
            #expect(events.read(after: 4) == nil)
        }

        @Test
        func `where no line is kept, a reader may go on only from the last one`() async throws {
            let events = ModelContextProtocol.Server.HTTP.Events(name: 1, retained: 0)
            events.append("a")
            events.append("b")
            #expect(events.read(after: 0) == nil)
            let reading = try #require(events.read(after: 1))
            #expect(reading.start == 2)
        }

        @Test
        func `who no longer waits for the first line gets none`() async {
            let events = ModelContextProtocol.Server.HTTP.Events()
            let waiting = _Concurrency::Task { await events.first() }
            waiting.cancel()
            guard case .response(nil) = await waiting.value else {
                Issue.record("a line that no one wrote")
                return
            }
        }

        @Test
        func `a stream is read by a reader that names no actor`() async throws {
            let events = ModelContextProtocol.Server.HTTP.Events()
            events.append("one")
            let read = events.read()
            let reading = try #require(read)
            var iterator = reading.makeAsyncIterator()
            let chunk = await iterator.next()
            #expect(chunk.map { String(decoding: $0.map(\.bitPattern), as: UTF8.self) } == "data: one\n\n")
        }
    }
#endif
