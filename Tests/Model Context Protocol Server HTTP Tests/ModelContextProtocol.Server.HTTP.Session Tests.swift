#if HTTP
    import Async_Promise
    import IETF_RFC_3986
    import IETF_RFC_9110
    import JSON
    @testable import Model_Context_Protocol_Server
    @testable import Model_Context_Protocol_Server_HTTP
    import Testing

    @Suite(.timeLimit(.minutes(1)))
    struct `ModelContextProtocol.Server.HTTP.Session Tests` {
        typealias Fixture = `ModelContextProtocol.Server.HTTP.Sessions Tests`
        typealias Whole = `ModelContextProtocol.Server.HTTP.Metadata Tests`

        @Test
        func `the end of a session stops its calls`() async throws {
            let started = Async.Gate()
            let stopped = Async.Gate()
            let tool = Fixture.tool("wait") { _, _ in
                started.open()
                await withTaskCancellationHandler {
                    await stopped.wait()
                } onCancel: {
                    stopped.open()
                }
                return .failure("end")
            }
            let client = try await Fixture.session(Fixture.http(Fixture.instance([tool])))
            let events = await client.send(.post, Fixture.call(1, "wait")).events
            await started.wait()
            #expect(await client.send(.delete).status == .noContent)
            await stopped.wait()
            _ = events
        }

        @Test
        func `the streams of a session that made room end`() async throws {
            let http = Fixture.http(Fixture.instance(), limit: 1)
            let one = try await Fixture.session(http)
            let events = try #require(await one.send(.get).events)
            let two = try await Fixture.session(http)
            #expect(await events.next() == nil)
            let three = try await Fixture.session(http)
            let ping = #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#
            #expect(await two.send(.post, ping).status == .notFound)
            #expect(await three.send(.post, ping).status == .ok)
        }

        @Test
        func `a session that ended takes no other's place in the order`() async throws {
            let http = Fixture.http(Fixture.instance(), limit: 2)
            let ping = #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#
            let one = try await Fixture.session(http)
            let two = try await Fixture.session(http)
            #expect(await two.send(.delete).status == .noContent)
            let three = try await Fixture.session(http)
            let four = try await Fixture.session(http)
            #expect(await one.send(.post, ping).status == .notFound)
            #expect(await three.send(.post, ping).status == .ok)
            #expect(await four.send(.post, ping).status == .ok)
        }

        @Test
        func `a request without a session leaves no client behind`() async throws {
            let tool = Fixture.tool("steps") { _, context in
                context.progress(1)
                return .failure("end")
            }
            let client = Whole.client([tool])
            let shared = client.http.instance
            let news = #"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":7,"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28"}}}"#
            #expect(await client.send(.post, news).status == .accepted)
            #expect(shared.connections.isEmpty)
            let bare = #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28"}}}"#
            #expect(await client.send(.post, bare, Whole.fields("tools/list")).status == .badRequest)
            #expect(shared.connections.isEmpty)
            #expect(await client.send(.post, Whole.body("tools/list"), Whole.fields("tools/list")).status == .ok)
            #expect(shared.connections.isEmpty)
            let body = Whole.body("tools/call", #""name":"steps""#, meta: #""progressToken":"p","#)
            var events = await client.send(.post, body, Whole.fields("tools/call", "steps")).events
            #expect(await events?.next() != nil)
            #expect(shared.connections.count == 1)
            events = nil
            #expect(shared.connections.isEmpty)
        }

        @Test
        func `a session keeps no stream for what is answered whole`() async throws {
            let sessions = ModelContextProtocol.Server.HTTP.Sessions(unguessable: { "s" })
            let session = sessions.new(Fixture.instance(), for: .init(method: .get, target: .origin(path: ["mcp"], query: nil), headers: []))
            sessions.keep(session)
            let http = ModelContextProtocol.Server.HTTP(Fixture.instance(), sessions: sessions)
            let client = Fixture.Client(http: http, fields: [("Accept", "application/json, text/event-stream"), ("Mcp-Session-Id", "s")])
            _ = await client.send(.post, #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#)
            #expect(session.stream(1) == nil)
            #expect(session.stream(0) === session.standing)
            session.close()
        }

        @Test
        func `an initialize that fails leaves no client behind`() async throws {
            let http = Fixture.http(Fixture.instance())
            for line in [#"{"jsonrpc":"2.0","method":"initialize"}"#, #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}"#] {
                #expect(await Fixture.Client(http: http).send(.post, line).status == .badRequest)
                #expect(http.instance.connections.isEmpty)
            }
        }

        @Test
        func `a request that is given up before its first line is accepted and stopped`() async throws {
            let started = Async.Gate()
            let stopped = Async.Gate()
            let tool = Fixture.tool("wait") { _, _ in
                started.open()
                await withTaskCancellationHandler {
                    await stopped.wait()
                } onCancel: {
                    stopped.open()
                }
                return .failure("end")
            }
            let client = Whole.client([tool])
            let sending = _Concurrency::Task { await client.send(.post, Whole.body("tools/call", #""name":"wait""#), Whole.fields("tools/call", "wait")).status }
            await started.wait()
            sending.cancel()
            #expect(await sending.value == .accepted)
            await stopped.wait()
            #expect(client.http.instance.connections.isEmpty)
        }

        @Test
        func `a reader whose stream is taken over is let go`() async throws {
            let events = ModelContextProtocol.Server.HTTP.Events(name: 1, retained: 4)
            events.append("a")
            let first = try #require(events.read())
            #expect(await events.next(from: 0, for: first.lease.reader)?.line == "a")
            let next = _Concurrency::Task { await events.next(from: 1, for: first.lease.reader)?.line }
            for _ in 0..<100 { await _Concurrency::Task.yield() }
            let second = try #require(events.read(after: 0))
            #expect(await next.value == nil)
            events.append("b")
            #expect(await events.next(from: 1, for: second.lease.reader)?.line == "b")
        }

        @Test
        func `an argument that is empty is written as nothing encoded`() async throws {
            let body = Whole.body("tools/call", #""name":"marked","arguments":{"region":""}"#)
            #expect(await Whole.client().send(.post, body, Whole.fields("tools/call", "marked") + [("Mcp-Param-Region", "=?base64??=")]).status == .ok)
        }

        @Test
        func `no answer of a gate is stored, whatever it says`() async {
            let gate = ModelContextProtocol.Server.Gate { _ in
                .init(status: .forbidden, headers: [.init(name: .cacheControl, value: .init(unchecked: "public"))], content: [])
            }
            let reply = await Fixture.Client(http: ModelContextProtocol.Server.HTTP(Fixture.instance(), gates: [gate])).send()
            #expect(reply.headers[.cacheControl].map(\.text) == ["no-store"])
        }
    }
#endif
