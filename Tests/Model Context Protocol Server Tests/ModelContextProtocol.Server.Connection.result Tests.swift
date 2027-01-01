import Async_Promise
import JSON
import Lock
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

@testable import Model_Context_Protocol_Server

@Suite(.hang)
struct `ModelContextProtocol.Server.Connection.result Tests` {
    typealias MCP = ModelContextProtocol
    typealias Fixture = `ModelContextProtocol.Server.Connection Tests`
    typealias Tasks = `ModelContextProtocol.Server.Tasks Tests`

    static func waiting(until stopped: Async.Gate, after started: Async.Gate = Async.Gate()) -> MCP.Server.Tool {
        Tasks.tool("wait", .optional) { _, _ in
            started.open()
            let gate = Async.Gate()
            await withTaskCancellationHandler {
                await gate.wait()
            } onCancel: {
                gate.open()
                stopped.open()
            }
            return .failure("stopped")
        }
    }

    @Test
    func `a client that is done leaves the server, and one that goes away stops its calls`() async throws {
        let stopped = Async.Gate()
        let started = Async.Gate()
        let shared = MCP.Server.Instance(Fixture.server([Self.waiting(until: stopped, after: started)]))
        let done = try await Client(shared, .`2025-11-25`)
        let gone = try await Client(shared, .`2025-11-25`)
        #expect(shared.connections.count == 2)
        await done.connection.finish()
        #expect(shared.connections.count == 1)
        gone.ask(1, "tools/call", #""name":"wait""#)
        await started.wait()
        gone.connection.close()
        await stopped.wait()
        #expect(shared.connections.isEmpty)
    }

    @Test
    func `a call that comes after the end is not begun`() async throws {
        let client = try await Client(Fixture.server([Self.waiting(until: Async.Gate())]), .`2025-11-25`)
        client.connection.close()
        #expect(String(try await client.call(1, "tools/call", #""name":"wait""#).error.message) == "The request was cancelled")
    }

    @Test
    func `the tasks of a client that is done are cancelled, and it is told so`() async throws {
        let stopped = Async.Gate()
        let client = try await Tasks.client([Self.waiting(until: stopped)], Tasks.Watch().tasks())
        _ = try await client.call(1, "tools/call", #""name":"wait","task":{}"#)
        await client.connection.finish()
        await stopped.wait()
        #expect(String(try await client.next().params.status) == "cancelled")
    }

    @Test
    func `a task whose time is over is stopped, leaves the list and makes room`() async throws {
        let stopped = Async.Gate()
        let watch = Tasks.Watch()
        let client = try await Tasks.client([Self.waiting(until: stopped)], watch.tasks(limit: 1))
        _ = try await client.call(1, "tools/call", #""name":"wait","task":{"ttl":1000}"#)
        watch.seconds.withLock { $0 += 1 }
        client.ask(2, "tasks/list")
        #expect(String(try await client.next().params.status) == "cancelled")
        #expect(try await client.next().result.tasks.array?.isEmpty == true)
        await stopped.wait()
        _ = try await client.call(3, "tools/call", #""name":"wait","task":{"ttl":1000}"#)
        watch.seconds.withLock { $0 += 1 }
        client.ask(4, "tools/call", #""name":"wait","task":{"ttl":1000}"#)
        while true {
            let message = try await client.next()
            guard Int(message.id) == 4 else { continue }
            #expect(String(message.result.task.status) == "working")
            break
        }
    }

    @Test
    func `who no longer waits for a task's result is not asked its questions`() async throws {
        let gate = Async.Gate()
        let tool = Tasks.tool("ask", .required) { _, context throws(JSONRPC.Error) in
            await gate.wait()
            return .failure("\(try await context.roots().count)")
        }
        let client = try await Tasks.client([tool], Tasks.Watch().tasks(), capabilities: #"{"roots":{}}"#)
        _ = try await client.call(1, "tools/call", #""name":"ask","task":{}"#)
        client.ask(2, "tasks/result", #""taskId":"task-1""#)
        #expect(Int(try await client.call(3, "ping").id) == 3)
        client.connection.receive(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":2}}"#)
        await client.connection.idle()
        gate.open()
        #expect(String(try await client.next().params.status) == "input_required")
        #expect(Int(try await client.call(4, "ping").id) == 4)
        client.ask(5, "tasks/result", #""taskId":"task-1""#)
        #expect(String(try await client.next().method) == "roots/list")
    }

    @Test
    func `the refusal of a call says whether it must or may not be a task`() async throws {
        let tools = [Tasks.tool("never", .forbidden) { _, _ in .failure("never") }, Tasks.tool("always", .required) { _, _ in .failure("always") }]
        let client = try await Tasks.client(tools, Tasks.Watch().tasks())
        #expect(String(try await client.call(1, "tools/call", #""name":"never","task":{}"#).error.message) == "The tool does not run as a task")
        #expect(String(try await client.call(2, "tools/call", #""name":"always""#).error.message) == "The tool runs only as a task")
    }

    @Test
    func `a task that is over leaves room for another`() async throws {
        let client = try await Tasks.client([Tasks.tool("quick", .required) { _, _ in .failure("quick") }], Tasks.Watch().tasks(limit: 1))
        for (id, name) in [(1, "task-1"), (3, "task-2")] {
            client.ask(id, "tools/call", #""name":"quick","task":{}"#)
            var messages = [try await client.next(), try await client.next()]
            messages.sort { $0.id.isNull && !$1.id.isNull }
            #expect(String(messages[0].params.status) == "failed")
            #expect(String(messages[1].result.task.taskId) == name)
        }
    }

    @Test
    func `a question and a listener are forgotten when they are over`() async throws {
        let tool = Fixture.tool("ask") { _, context throws(JSONRPC.Error) in .failure("\(try await context.roots().count)") }
        let old = try await Client(Fixture.server([tool]), .`2025-11-25`, capabilities: #"{"roots":{}}"#)
        old.ask(1, "tools/call", #""name":"ask""#)
        old.answer(try await old.next(), #"{"roots":[]}"#)
        _ = try await old.next()
        #expect(old.connection.state.withLock { $0.asked.isEmpty })
        let new = try await Client(Fixture.server([]), .`2026-07-28`)
        _ = try await new.call(9, "subscriptions/listen", #""notifications":{"resourcesListChanged":true}"#)
        #expect(new.connection.state.withLock { $0.listeners.count } == 1)
        new.connection.receive(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":9}}"#)
        await new.connection.idle()
        #expect(new.connection.state.withLock { $0.listeners.isEmpty })
    }

    @Test
    func `a client that is done is asked nothing more, and its call ends`() async throws {
        let tool = Fixture.tool("ask") { _, context throws(JSONRPC.Error) in .failure("\(try await context.roots().count)") }
        let client = try await Client(Fixture.server([tool]), .`2025-11-25`, capabilities: #"{"roots":{}}"#)
        client.ask(1, "tools/call", #""name":"ask""#)
        #expect(String(try await client.next().method) == "roots/list")
        await client.connection.finish()
        #expect(String(try await client.next().error.message) == "There is no client to ask")
    }

    @Test(arguments: MCP.Version.all)
    func `a handler knows the name of its client`(version: MCP.Version) async throws {
        let tool = Fixture.tool("who") { _, context in .failure(context.client?.name ?? "nobody") }
        let client = try await Client(Fixture.server([tool]), version)
        let meta = version.initializes ? "" : #""io.modelcontextprotocol/clientInfo":{"name":"values","version":"1"}"#
        #expect(String(try await client.call(1, "tools/call", #""name":"who""#, meta: meta).result.content[0].text)?.contains("values") == true)
    }

    @Test
    func `what is no URI names no resource to subscribe to`() async throws {
        let client = try await Client(Fixture.server([]), .`2025-11-25`)
        let answer = try await client.call(1, "resources/subscribe", #""uri":"not a uri""#)
        #expect(Int(answer.error.code) == -32002)
        #expect(String(answer.error.data.uri) == "not a uri")
    }

    @Test
    func `a listener is promised the changes of what the server has`() async throws {
        let asked = #""notifications":{"toolsListChanged":true,"resourcesListChanged":true,"resourceSubscriptions":["note://one"]}"#
        let with = try await Client(Fixture.server([]), .`2026-07-28`)
        let promised = try await with.call(1, "subscriptions/listen", asked).params.notifications
        #expect(promised.serialize() == #"{"resourcesListChanged":true,"resourceSubscriptions":["note://one"]}"#)
        var server = Fixture.server([Fixture.tool("a") { _, _ in .failure("a") }])
        server.resources = []
        let without = try await Client(server, .`2026-07-28`)
        #expect(try await without.call(1, "subscriptions/listen", asked).params.notifications.serialize() == #"{"toolsListChanged":true}"#)
    }

    @Test
    func `a client that lacks only sampling is told to offer sampling alone`() async throws {
        let sampling = `ModelContextProtocol.Server.Context Tests`.sampling
        let tool = Fixture.tool("sample") { _, context throws(JSONRPC.Error) in .failure(try await context.sample(sampling).model) }
        let client = try await Client(Fixture.server([tool]), .`2026-07-28`)
        let refused = try await client.call(1, "tools/call", #""name":"sample""#)
        #expect(refused.error.data.requiredCapabilities.serialize() == #"{"sampling":{}}"#)
    }
}

extension ModelContextProtocol.Server.Connection {
    func idle() async {
        let gate = state.withLock { state -> Async.Gate? in
            guard !state.running.isEmpty else { return nil }
            let gate = state.idle ?? Async.Gate()
            state.idle = gate
            return gate
        }
        await gate?.wait()
    }
}
