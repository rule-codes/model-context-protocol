#if ClientHTTP && HTTP
    import Byte
    import Clock_Concurrency
    import Either
    import HTTP
    import HTTP_Client
    import HTTP_Server
    import IETF_RFC_3986
    import IETF_RFC_6750
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON
    @testable import Model_Context_Protocol_Client
    import Model_Context_Protocol_Client_HTTP
    import Model_Context_Protocol_Server
    import Model_Context_Protocol_Server_HTTP
    import Testing

    typealias MCP = ModelContextProtocol
    typealias Request = IETF.RFC.`9110`.Message.Request<[Byte]>
    typealias Response = IETF.RFC.`9110`.Message.Response<[Byte]>

    final class Site: Sendable {
        private let requests = Log<Request>()
        private let answer: @Sendable (Request, JSON) async -> Response

        init(_ answer: @escaping @Sendable (Request, JSON) async -> Response) { self.answer = answer }

        var heard: [Request] { requests.all }

        var client: HTTP.Client {
            HTTP.Client.answered { request in
                self.requests.append(request)
                return await self.answer(request, Self.message(request))
            }
        }

        static func message(_ request: Request) -> JSON {
            guard let content = request.content, !content.isEmpty else { return .null }
            do { return try JSON.parse(String(decoding: content.map(\.bitPattern), as: UTF8.self)) } catch { return .null }
        }

        static func header(_ name: String, of request: Request) -> String? {
            request.headers[IETF.RFC.`9110`.Field.Name(unchecked: name)].first?.text
        }

        static func response(_ status: IETF.RFC.`9110`.Status, _ type: String, _ text: String, _ headers: [(String, String)] = []) -> Response {
            Response(
                status: status,
                headers: .init(
                    ([("Content-Type", type)] + headers).map { .init(name: .init(unchecked: $0.0), value: .init(unchecked: $0.1)) }
                ),
                content: [Byte](utf8: text)
            )
        }

        static func json(_ message: JSON, _ result: String, _ headers: [(String, String)] = []) -> Response {
            response(.ok, "application/json", #"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"result":\#(result)}"#, headers)
        }

        static func events(_ text: String) -> Response { response(.ok, "text/event-stream; charset=utf-8", text) }

        static func opening(_ message: JSON, session: String? = nil) -> Response? {
            switch String(message.method) {
            case "server/discover": return response(.badRequest, "text/plain", "no session")
            case "notifications/initialized": return Response(status: .accepted)

            case "initialize":
                return json(
                    message,
                    #"{"protocolVersion":"2025-11-25","capabilities":{"tools":{}},"serverInfo":{"name":"old","version":"1"}}"#,
                    session.map { [("Mcp-Session-Id", $0)] } ?? []
                )

            default: return nil
            }
        }

        static let discovered =
            #"{"resultType":"complete","supportedVersions":["2026-07-28"],"capabilities":{"tools":{},"resources":{}},"ttlMs":0,"cacheScope":"private"}"#
    }

    @Suite
    struct `ModelContextProtocol.Client.Transport.http Tests` {
        static func run<Value>(
            _ client: HTTP.Client,
            clock: some Swift::Clock<Duration> = Clock.Test(),
            telling notices: AsyncStream<MCP.Client.Notice>.Continuation? = nil,
            _ body: (MCP.Client) async throws(MCP.Client.Error) -> Value
        ) async throws -> Value {
            let endpoint = try IETF.RFC.`3986`.URI("https://example.com/mcp")
            let settings = MCP.Client.Settings(info: .init(name: "test", version: "1"), notice: { notices?.yield($0) })
            do throws(Either<MCP.Client.Error, MCP.Client.Error>) {
                return try await MCP.Client.run(over: .http(endpoint, over: client, clock: clock), as: settings, clock: clock, body)
            } catch {
                switch error {
                case .left(let error), .right(let error): throw error
                }
            }
        }

        static let server = MCP.Server(
            name: "own",
            version: "1.0.0",
            tools: [
                MCP.Server.Tool(name: "echo", description: "Echoes.", input: .object([("type", "object")]), environment: .unmodified) { arguments in
                    MCP.Tool.Call.Result(value: .object([("said", arguments["text"])]))
                }
            ]
        )

        @Test
        func `the package's own server is used over HTTP`() async throws {
            let host = MCP.Server.HTTP(server: Self.server)
            let site = Site { request, _ in await host.respond(to: request) }
            try await Self.run(site.client) { client throws(MCP.Client.Error) in
                #expect(try await client.tools().map(\.name) == ["echo"])
                let said = try await client.call(MCP.Tool.Call(name: "echo", arguments: ["text": "hi"]))
                #expect(said.structuredContent?["said"]?.string == "hi")
            }
            let posts = site.heard.filter { $0.method == .post }
            #expect(posts.allSatisfy { Site.header("Content-Type", of: $0) == "application/json" })
            #expect(posts.allSatisfy { Site.header("Accept", of: $0) == "application/json, text/event-stream" })
            #expect(Site.header("MCP-Protocol-Version", of: try #require(posts.last)) == "2026-07-28")
        }

        @Test
        func `a refusal for lack of a token is told, and a token opens the server`() async throws {
            let host = MCP.Server.HTTP(server: Self.server, gates: [.bearer { $0.token == "good" }])
            let site = HTTP.Client.answered { request in await host.respond(to: request) }
            await #expect(throws: MCP.Client.Error.status(401)) { try await Self.run(site) { client throws(MCP.Client.Error) in try await client.tools() } }
            let open = try site.bearer(IETF.RFC.`6750`.Bearer(token: "good"))
            #expect(try await Self.run(open) { client throws(MCP.Client.Error) in try await client.tools() }.count == 1)
        }

        @Test
        func `the session of an older revision is carried and ended`() async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                if request.method == .delete { return Response(status: .noContent) }
                return Site.opening(message, session: "s1") ?? Site.json(message, #"{"tools":[]}"#)
            }
            try await Self.run(site.client) { client throws(MCP.Client.Error) in #expect(try await client.tools().isEmpty) }
            let list = site.heard.first { String(Site.message($0).method) == "tools/list" }
            #expect(Site.header("Mcp-Session-Id", of: try #require(list)) == "s1")
            let last = try #require(site.heard.last)
            #expect(last.method == .delete && Site.header("Mcp-Session-Id", of: last) == "s1")
        }

        @Test
        func `a session that the server ended ends the call`() async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                return Site.opening(message, session: "s1") ?? Response(status: .notFound)
            }
            await #expect(throws: MCP.Client.Error.ended) {
                try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.tools() }
            }
        }

        @Test
        func `an event stream gives progress and then the answer`() async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                if let opening = Site.opening(message) { return opening }
                let token = message.params["_meta"].progressToken.serialize()
                return Site.events(
                    """
                    : keep
                    data: {"jsonrpc":"2.0","method":"notifications/progress","params":{"progressToken":\(token),"progress":0.5}}

                    data: {"jsonrpc":"2.0","id":\(message.id.serialize()),"result":{"content":[]}}


                    """
                )
            }
            let seen = Log<Double>()
            _ = try await Self.run(site.client) { client throws(MCP.Client.Error) in
                try await client.call(
                    MCP.Tool.Call(name: "slow"),
                    options: MCP.Client.Options(progress: { progress in seen.append(progress.progress) })
                )
            }
            #expect(seen.all == [0.5])
        }

        @Test
        func `a broken stream is taken up from the last event`() async throws {
            let clock = Told()
            let ids = Log<String>()
            let site = Site { request, message in
                if request.method == .get {
                    guard Site.header("Last-Event-ID", of: request) == "e1" else { return Response(status: .methodNotAllowed) }
                    return Site.events("id: e2\ndata: {\"jsonrpc\":\"2.0\",\"id\":\(ids.all.first ?? "0"),\"result\":{\"content\":[]}}\n\n")
                }
                if let opening = Site.opening(message) { return opening }
                ids.append(message.id.serialize())
                return Site.events("id: e1\nretry: 250\ndata:\n\n")
            }
            async let time: Void = clock.pass(.milliseconds(250))
            let result = try await Self.run(site.client, clock: clock) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: "slow")) }
            await time
            #expect(result.content.isEmpty)
        }

        @Test
        func `an answer in a batch is the answer`() async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                let answer = #"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"result":{"tools":[]}}"#
                return Site.opening(message)
                    ?? Site.events("data: [{\"jsonrpc\":\"2.0\",\"method\":\"notifications/tools/list_changed\"},\(answer)]\n\n")
            }
            #expect(try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.tools() }.isEmpty)
        }

        @Test
        func `a refusal of access keeps its status, whatever its body says`() async throws {
            let site = Site { _, _ in Site.response(.forbidden, "application/json", #"{"jsonrpc":"2.0","error":{"code":-32000,"message":"no"}}"#) }
            await #expect(throws: MCP.Client.Error.status(403)) { try await Self.run(site.client) { _ throws(MCP.Client.Error) in } }
            #expect(site.heard.count == 1)
        }

        @Test
        func `a stream that ends without an answer fails the call`() async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                return Site.opening(message) ?? Site.events(": nothing\n\n")
            }
            await #expect(throws: MCP.Client.Error.ended) {
                try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.tools() }
            }
        }

        @Test
        func `messages of the server arrive over a stream of their own`() async throws {
            let told = AsyncStream.makeStream(of: MCP.Client.Notice.self)
            let site = Site { request, message in
                if request.method == .get {
                    return Site.events("id: g1\ndata: {\"jsonrpc\":\"2.0\",\"method\":\"notifications/tools/list_changed\"}\n\n")
                }
                return Site.opening(message, session: "s") ?? Site.json(message, "{}")
            }
            let first = try await Self.run(site.client, telling: told.continuation) { _ throws(MCP.Client.Error) in
                for await notice in told.stream { return notice as MCP.Client.Notice? }
                return nil
            }
            #expect(first == .tools)
        }

        @Test(arguments: [("not json", "application/json"), (#"{"jsonrpc":"2.0","id":999,"result":{}}"#, "application/json")])
        func `an answer that is wrong fails the call`(text: String, type: String) async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                return Site.opening(message) ?? Site.response(.ok, type, text)
            }
            do {
                _ = try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.tools() }
                Issue.record("a wrong answer was taken")
            } catch let error as MCP.Client.Error {
                guard case .malformed = error else { throw error }
            }
        }

        @Test
        func `a server that cannot be reached is no older server`() async throws {
            let gone = HTTP.Client(send: { _ throws(HTTP.Client.Error) in throw .unreachable })
            await #expect(throws: MCP.Client.Error.unreachable) { try await Self.run(gone) { _ throws(MCP.Client.Error) in } }
        }
    }

    extension `ModelContextProtocol.Client.Transport.http Tests` {
        static let tools = #"""
            {"resultType":"complete","ttlMs":0,"cacheScope":"private","tools":[
            {"name":"sql","inputSchema":{"type":"object","properties":{"region":{"type":"string","x-mcp-header":"Region"},"deep":{"type":"object","properties":{"dry":{"type":"boolean","x-mcp-header":"Dry"}}},"n":{"type":"integer","x-mcp-header":"N"}}}},
            {"name":"twice","inputSchema":{"type":"object","properties":{"a":{"type":"string","x-mcp-header":"X"},"b":{"type":"string","x-mcp-header":"x"}}}},
            {"name":"number","inputSchema":{"type":"object","properties":{"a":{"type":"number","x-mcp-header":"X"}}}},
            {"name":"space","inputSchema":{"type":"object","properties":{"a":{"type":"string","x-mcp-header":"X Y"}}}},
            {"name":"items","inputSchema":{"type":"object","properties":{"a":{"type":"array","items":{"type":"string","x-mcp-header":"X"}}}}}]}
            """#

        @Test
        func `the newest revision mirrors a call in the headers, and leaves out tools whose marks are wrong`() async throws {
            let site = Site { _, message in
                switch String(message.method) {
                case "server/discover": Site.json(message, Site.discovered)
                case "tools/list": Site.json(message, Self.tools)
                default: Site.json(message, #"{"resultType":"complete","content":[]}"#)
                }
            }
            let names = try await Self.run(site.client) { client throws(MCP.Client.Error) in
                let names = try await client.tools().map(\.name)
                _ = try await client.call(MCP.Tool.Call(name: "sql", arguments: ["region": "Zürich", "deep": ["dry": true]]))
                return names
            }
            #expect(names == ["sql"])
            let call = try #require(site.heard.last)
            #expect(Site.header("MCP-Protocol-Version", of: call) == "2026-07-28")
            #expect(Site.header("Mcp-Method", of: call) == "tools/call")
            #expect(Site.header("Mcp-Name", of: call) == "sql")
            #expect(Site.header("Mcp-Param-Region", of: call) == "=?base64?WsO8cmljaA==?=")
            #expect(Site.header("Mcp-Param-Dry", of: call) == "true")
            #expect(Site.header("Mcp-Param-N", of: call) == nil)
            #expect(!site.heard.contains { $0.method == .get })
        }

        @Test(arguments: [
            ("us-west1", "us-west1"), ("Hello, 世界", "=?base64?SGVsbG8sIOS4lueVjA==?="), (" padded ", "=?base64?IHBhZGRlZCA=?="),
            ("line1\nline2", "=?base64?bGluZTEKbGluZTI=?="), ("=?base64?literal?=", "=?base64?PT9iYXNlNjQ/bGl0ZXJhbD89?="),
        ])
        func `a name is written as the specification's examples show`(name: String, field: String) async throws {
            let site = Site { _, message in
                String(message.method) == "server/discover"
                    ? Site.json(message, Site.discovered) : Site.json(message, #"{"resultType":"complete","content":[]}"#)
            }
            _ = try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: name)) }
            #expect(Site.header("Mcp-Name", of: try #require(site.heard.last)) == field)
        }

        @Test
        func `a cancelled call of the newest revision closes its stream and sends no message`() async throws {
            let started = AsyncStream.makeStream(of: Void.self)
            let closed = AsyncStream.makeStream(of: Void.self)
            let site = Site { _, message in Site.json(message, Site.discovered) }
            let client = HTTP.Client(
                streaming: HTTP.Client.Streaming { request throws(HTTP.Client.Error) in
                    guard String(Site.message(request).method) == "tools/call" else { return try await site.client.stream(request) }
                    return .init(
                        status: .ok,
                        headers: [.init(name: .contentType, value: .init(unchecked: "text/event-stream"))],
                        content: HTTP.Client.Body {
                            HTTP.Client.Reader { () async throws(HTTP.Client.Error) in
                                started.continuation.yield()
                                for await _ in AsyncStream<Void>.makeStream().stream {}
                                closed.continuation.yield()
                                throw .interrupted
                            }
                        }
                    )
                }
            )
            try await Self.run(client) { client throws(MCP.Client.Error) in
                let call = _Concurrency::Task { try await client.call(MCP.Tool.Call(name: "slow")) }
                for await _ in started.stream { break }
                call.cancel()
                await #expect(throws: MCP.Client.Error.cancelled) { try await call.value }
                for await _ in closed.stream { break }
            }
            #expect(site.heard.count == 1)
        }
    }

    extension `ModelContextProtocol.Client.Transport.http Tests` {
        static let offering = MCP.Server.Instance(
            MCP.Server(
                info: MCP.Implementation(name: "own", version: "1"),
                tools: [
                    MCP.Server.Tool(definition: MCP.Tool(name: "ask", inputSchema: ["type": "object"])) { _, context throws(JSONRPC.Error) in
                        context.progress(1)
                        return MCP.Tool.Call.Result(content: [.text(MCP.Content.Text(try await context.roots()[0].uri.value))])
                    }
                ],
                resources: [MCP.Server.Resource(definition: MCP.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "note://one"), name: "one")) { _ in "first" }],
                prompts: [
                    MCP.Server.Prompt(definition: MCP.Prompt(name: "greet")) { _, _ in
                        MCP.Prompt.Get.Result(messages: [MCP.Prompt.Message(role: .user, content: .text(MCP.Content.Text("Hello")))])
                    }
                ],
                completions: [MCP.Server.Completion(of: "who", in: .prompt(name: "greet", title: nil)) { _, _, _ in ["ann"] }]
            )
        )

        static func site(_ host: MCP.Server.HTTP) -> HTTP.Client {
            HTTP.Client(
                streaming: .answered { request in
                    switch await host.answer(to: request) {
                    case .whole(let response):
                        Response.streamed(response.status, response.headers, response.content.map { HTTP.Client.Body(chunks: [$0]) })

                    case .streamed(let response):
                        Response.streamed(response.status, response.headers, response.content.map(Response.body))
                    }
                }
            )
        }

        @Test(arguments: [MCP.Version.`2025-03-26`, .`2025-06-18`, .`2025-11-25`, .`2026-07-28`])
        func `everything the package's own server offers is used over HTTP`(version: MCP.Version) async throws {
            let host = MCP.Server.HTTP(Self.offering, sessions: MCP.Server.HTTP.Sessions(unguessable: { "session" }))
            let settings = MCP.Client.Settings(
                info: MCP.Implementation(name: "test", version: "1"),
                versions: [version],
                answers: MCP.Client.Answers(roots: { () throws(JSONRPC.Error) in [MCP.Root(uri: IETF.RFC.`3986`.URI(unchecked: "file:///work"))] })
            )
            let transport = MCP.Client.Transport.http(try IETF.RFC.`3986`.URI("https://example.com/mcp"), over: Self.site(host), clock: Clock.Test())
            let seen = Log<Double>()
            try await MCP.Client.run(over: transport, as: settings, clock: Clock.Test()) { client throws(MCP.Client.Error) in
                #expect(client.agreement.version == version)
                #expect(try await client.resources().map(\.name) == ["one"])
                #expect(try await client.read(MCP.Resource.Read(uri: IETF.RFC.`3986`.URI(unchecked: "note://one"))).contents.map(\.body) == [.text("first")])
                #expect(try await client.prompts().map(\.name) == ["greet"])
                #expect(try await client.prompt(MCP.Prompt.Get(name: "greet")).messages.count == 1)
                let who = MCP.Completion(reference: .prompt(name: "greet", title: nil), argument: .init(name: "who", value: ""))
                #expect(try await client.complete(who).values == ["ann"])
                let options = MCP.Client.Options(progress: { progress in seen.append(progress.progress) })
                let asked = try await client.call(MCP.Tool.Call(name: "ask"), options: options)
                #expect(asked.content == [.text(MCP.Content.Text("file:///work"))])
            }
            #expect(seen.all.first == 1)
        }
    }

    extension Response {
        static func body(_ chunks: HTTP.Server.Answer.Chunks) -> HTTP.Client.Body {
            HTTP.Client.Body {
                var iterator = chunks.makeAsyncIterator()
                return HTTP.Client.Reader { () async throws(HTTP.Client.Error) -> [Byte]? in
                    do throws(HTTP.Server.Answer.Chunks.Error) {
                        return try await iterator.next(isolation: #isolation)
                    } catch {
                        throw .interrupted
                    }
                }
            }
        }

        static func streamed(
            _ status: IETF.RFC.`9110`.Status,
            _ headers: IETF.RFC.`9110`.Message.Headers,
            _ content: HTTP.Client.Body?
        ) -> IETF.RFC.`9110`.Message.Response<HTTP.Client.Body> {
            IETF.RFC.`9110`.Message.Response(status: status, headers: headers, content: content)
        }
    }

    extension `ModelContextProtocol.Client.Transport.http Tests` {
        @Test
        func `a number is mirrored, and a mark inside a choice leaves the tool out`() async throws {
            let tools = #"""
                {"resultType":"complete","ttlMs":0,"cacheScope":"private","tools":[
                {"name":"count","inputSchema":{"type":"object","properties":{"n":{"type":"integer","x-mcp-header":"N"}}}},
                {"name":"choice","inputSchema":{"type":"object","anyOf":[{"properties":{"a":{"type":"string","x-mcp-header":"A"}}}]}}]}
                """#
            let site = Site { _, message in
                switch String(message.method) {
                case "server/discover": Site.json(message, Site.discovered)
                case "tools/list": Site.json(message, tools)
                default: Site.json(message, #"{"resultType":"complete","content":[]}"#)
                }
            }
            let names = try await Self.run(site.client) { client throws(MCP.Client.Error) in
                let names = try await client.tools().map(\.name)
                _ = try await client.call(MCP.Tool.Call(name: "count", arguments: ["n": 5]))
                return names
            }
            #expect(names == ["count"])
            #expect(Site.header("Mcp-Param-N", of: try #require(site.heard.last)) == "5")
        }

        @Test
        func `a refusal that says why is told with its reason`() async throws {
            let site = Site { _, message in
                Site.opening(message)
                    ?? Site.response(
                        .badRequest,
                        "application/json",
                        #"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"error":{"code":-32602,"message":"no such tool"}}"#
                    )
            }
            await #expect(throws: MCP.Client.Error.refused(JSONRPC.Error(code: .invalidParams, message: "no such tool"))) {
                try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: "none")) }
            }
        }
    }

    extension `ModelContextProtocol.Client.Transport.http Tests` {
        static func failing(
            _ failure: HTTP.Client.Error,
            when isFailing: @escaping @Sendable (Request) -> Bool,
            else site: Site
        ) -> HTTP.Client {
            HTTP.Client(send: { request throws(HTTP.Client.Error) in
                if isFailing(request) { throw failure }
                return try await site.client.send(request)
            })
        }

        static func newest(_ answer: @escaping @Sendable (JSON) -> Response) -> Site {
            Site { _, message in String(message.method) == "server/discover" ? Site.json(message, Site.discovered) : answer(message) }
        }

        static func failure<Value>(_ client: HTTP.Client, _ body: (MCP.Client) async throws(MCP.Client.Error) -> Value) async throws -> MCP.Client.Error? {
            do {
                _ = try await run(client, body)
                return nil
            } catch let error as MCP.Client.Error {
                return error
            }
        }

        @Test
        func `a line that is no HTTP and one that breaks off fail as themselves`() async throws {
            let site = Site { _, message in Site.opening(message) ?? Site.json(message, "{}") }
            let garbled = Self.failing(.malformed, when: { _ in true }, else: site)
            guard case .malformed = try await Self.failure(garbled, { _ throws(MCP.Client.Error) in }) else {
                Issue.record("not malformed")
                return
            }
            let broken = Self.failing(.interrupted, when: { _ in true }, else: site)
            #expect(try await Self.failure(broken) { _ throws(MCP.Client.Error) in } == .ended)
        }

        @Test
        func `an answer without content is no answer`() async throws {
            let empty = Self.newest { _ in Response(status: .ok) }
            guard case .malformed = try await Self.failure(empty.client, { client throws(MCP.Client.Error) in try await client.tools() }) else {
                Issue.record("not malformed")
                return
            }
            let stream = Self.newest { _ in Response(status: .ok, headers: [.init(name: .contentType, value: .init(unchecked: "text/event-stream"))]) }
            #expect(try await Self.failure(stream.client) { client throws(MCP.Client.Error) in try await client.tools() } == .ended)
        }

        @Test
        func `an answer that breaks off fails the call`() async throws {
            let site = Self.newest { message in Site.json(message, "{}") }
            let client = HTTP.Client(
                streaming: HTTP.Client.Streaming { request throws(HTTP.Client.Error) in
                    guard String(Site.message(request).method) == "tools/list" else { return try await site.client.stream(request) }
                    return .init(
                        status: .ok,
                        headers: [.init(name: .contentType, value: .init(unchecked: "application/json"))],
                        content: HTTP.Client.Body { HTTP.Client.Reader { () async throws(HTTP.Client.Error) in throw .interrupted } }
                    )
                }
            )
            #expect(try await Self.failure(client) { client throws(MCP.Client.Error) in try await client.tools() } == .ended)
        }

        @Test
        func `an event that is no message is passed over`() async throws {
            let site = Self.newest { message in
                Site.events("data: hello\n\ndata: {\"jsonrpc\":\"2.0\",\"id\":\(message.id.serialize()),\"result\":{\"resultType\":\"complete\",\"content\":[]}}\n\n")
            }
            let result = try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: "a", arguments: ["b": 1])) }
            #expect(result.content.isEmpty)
        }

        @Test
        func `a refused listing is a refusal, and a tool without a name is no tool`() async throws {
            let refused = Self.newest { message in
                Site.response(.ok, "application/json", #"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"error":{"code":-1,"message":"no"}}"#)
            }
            let error = try await Self.failure(refused.client) { client throws(MCP.Client.Error) in try await client.tools() }
            #expect(error == .refused(JSONRPC.Error(code: .init(rawValue: -1), message: "no")))
            let nameless = Self.newest { message in
                Site.json(message, #"{"resultType":"complete","ttlMs":0,"cacheScope":"private","tools":[{"inputSchema":{"type":"object"}}]}"#)
            }
            guard case .malformed = try await Self.failure(nameless.client, { client throws(MCP.Client.Error) in try await client.tools() }) else {
                Issue.record("not malformed")
                return
            }
        }

        @Test
        func `a schema that is only yes marks nothing, and what is false is mirrored so`() async throws {
            let tools = #"""
                {"resultType":"complete","ttlMs":0,"cacheScope":"private","tools":[
                {"name":"open","inputSchema":{"type":"object","additionalProperties":true,"properties":{"any":true,"dry":{"type":"boolean","x-mcp-header":"Dry"}}}}]}
                """#
            let site = Self.newest { message in
                String(message.method) == "tools/list" ? Site.json(message, tools) : Site.json(message, #"{"resultType":"complete","content":[]}"#)
            }
            try await Self.run(site.client) { client throws(MCP.Client.Error) in
                #expect(try await client.tools().map(\.name) == ["open"])
                _ = try await client.call(MCP.Tool.Call(name: "open", arguments: ["dry": false]))
            }
            #expect(Site.header("Mcp-Param-Dry", of: try #require(site.heard.last)) == "false")
        }

        @Test
        func `a session whose end cannot be told is over all the same`() async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                return Site.opening(message, session: "s1") ?? Site.json(message, #"{"tools":[]}"#)
            }
            let client = Self.failing(.unreachable, when: { $0.method == .delete }, else: site)
            #expect(try await Self.run(client) { client throws(MCP.Client.Error) in try await client.tools() }.isEmpty)
        }

        @Test
        func `a stream that cannot be taken up is tried five times`() async throws {
            let clock = Told()
            let tries = Log<Request>()
            let site = Site { _, message in Site.opening(message) ?? Site.events("id: e1\ndata:\n\n") }
            let client = Self.failing(
                .unreachable,
                when: { request in
                    guard Site.header("Last-Event-ID", of: request) == "e1" else { return request.method == .get }
                    tries.append(request)
                    return true
                },
                else: site
            )
            async let time: Void = {
                for _ in 0..<5 { await clock.pass(.seconds(1)) }
            }()
            await #expect(throws: MCP.Client.Error.ended) {
                try await Self.run(client, clock: clock) { client throws(MCP.Client.Error) in try await client.tools() }
            }
            await time
            #expect(tries.all.count == 5)
        }

        @Test
        func `a client that is told twice that it began listens once`() async throws {
            let site = Site { request, message in
                if request.method == .get { return Response(status: .methodNotAllowed) }
                return Site.opening(message) ?? Site.json(message, #"{"tools":[]}"#)
            }
            try await Self.run(site.client) { client throws(MCP.Client.Error) in
                try await client.tell(MCP.Initialized())
                _ = try await client.tools()
            }
            #expect(site.heard.count { $0.method == .get } <= 1)
        }
    }

    extension `ModelContextProtocol.Client.Transport.http Tests` {
        @Test
        func `nothing is heard over a transport that was closed`() async throws {
            let site = Site { _, message in Site.json(message, "{}") }
            let transport = MCP.Client.Transport.http(try IETF.RFC.`3986`.URI("https://example.com/mcp"), over: site.client, clock: Clock.Test())
            await transport.close()
            #expect(try await transport.receive() == nil)
        }

        @Test
        func `the server's own stream is taken up again when it ends`() async throws {
            let told = AsyncStream.makeStream(of: MCP.Client.Notice.self)
            let gets = Log<Request>()
            let site = Site { request, message in
                if request.method == .get {
                    gets.append(request)
                    let kind = gets.all.count == 1 ? "tools" : "prompts"
                    guard gets.all.count < 3 else { return Response(status: .methodNotAllowed) }
                    return Site.events("id: g\(gets.all.count)\nretry: 0\ndata: {\"jsonrpc\":\"2.0\",\"method\":\"notifications/\(kind)/list_changed\"}\n\n")
                }
                return Site.opening(message, session: "s") ?? Site.json(message, "{}")
            }
            let heard = try await Self.run(site.client, telling: told.continuation) { _ throws(MCP.Client.Error) in
                var heard: [MCP.Client.Notice] = []
                for await notice in told.stream {
                    heard.append(notice)
                    if heard.count == 2 { break }
                }
                return heard
            }
            #expect(heard == [.tools, .prompts])
            #expect(gets.all.allSatisfy { Site.header("Accept", of: $0) == "text/event-stream" })
            #expect(Site.header("Last-Event-ID", of: try #require(gets.all.dropFirst().first)) == "g1")
        }

        @Test(arguments: [false, true])
        func `a call that is given up while it is sent or while it waits to go on is cancelled`(isSent: Bool) async throws {
            let clock = Told()
            let started = AsyncStream.makeStream(of: Void.self)
            let site = Site { _, message in Site.opening(message) ?? Site.events("id: e1\ndata:\n\n") }
            let client = HTTP.Client(send: { request throws(HTTP.Client.Error) in
                let response = try await site.client.send(request)
                guard String(Site.message(request).method) == "tools/call" else { return response }
                started.continuation.yield()
                guard !isSent else { return response }
                for await _ in AsyncStream<Void>.makeStream().stream {}
                throw .interrupted
            })
            try await Self.run(client, clock: clock) { client throws(MCP.Client.Error) in
                let call = _Concurrency::Task { try await client.call(MCP.Tool.Call(name: "slow")) }
                for await _ in started.stream { break }
                if isSent { await clock.pass(.seconds(1), advancing: false) }
                call.cancel()
                await #expect(throws: MCP.Client.Error.cancelled) { try await call.value }
            }
        }

        @Test
        func `a listing that comes as a stream leaves out the same tools`() async throws {
            let site = Self.newest { message in
                let tools = Self.tools.split(separator: "\n").joined()
                return Site.events("data: {\"jsonrpc\":\"2.0\",\"id\":\(message.id.serialize()),\"result\":\(tools)}\n\n")
            }
            #expect(try await Self.run(site.client) { client throws(MCP.Client.Error) in try await client.tools().map(\.name) } == ["sql"])
        }

        @Test
        func `a stream that breaks off is taken up from its last event`() async throws {
            let clock = Told()
            let ids = Log<String>()
            let site = Site { request, message in
                guard request.method == .get else { return Site.opening(message) ?? Response(status: .notFound) }
                guard Site.header("Last-Event-ID", of: request) == "e1" else { return Response(status: .methodNotAllowed) }
                return Site.events("data: {\"jsonrpc\":\"2.0\",\"id\":\(ids.all.first ?? "0"),\"result\":{\"tools\":[]}}\n\n")
            }
            let client = HTTP.Client(
                streaming: HTTP.Client.Streaming { request throws(HTTP.Client.Error) in
                    let message = Site.message(request)
                    guard String(message.method) == "tools/list" else { return try await site.client.stream(request) }
                    ids.append(message.id.serialize())
                    let said = Log<Bool>()
                    return .init(
                        status: .ok,
                        headers: [.init(name: .contentType, value: .init(unchecked: "text/event-stream"))],
                        content: HTTP.Client.Body {
                            HTTP.Client.Reader { () async throws(HTTP.Client.Error) in
                                guard said.all.isEmpty else { throw .interrupted }
                                said.append(true)
                                return [Byte](utf8: "id: e1\ndata:\n\n")
                            }
                        }
                    )
                }
            )
            async let time: Void = clock.pass(.seconds(1))
            #expect(try await Self.run(client, clock: clock) { client throws(MCP.Client.Error) in try await client.tools() }.isEmpty)
            await time
        }
    }
#endif
