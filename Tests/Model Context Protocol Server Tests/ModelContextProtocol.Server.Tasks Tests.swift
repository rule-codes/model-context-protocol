import Async_Promise
import Cardinal
import IETF_RFC_3986
import JSON
import Lock
import Model_Context_Protocol_Server
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing
import Time

@Suite(.hang)
struct `ModelContextProtocol.Server.Tasks Tests` {

    typealias Fixture = `ModelContextProtocol.Server.Connection Tests`

    final class Watch: Sendable {
        // SAFETY: the time is read and moved by synchronous code; no other state goes with it.
        let seconds = Lock<Int64>(1_700_000_000)

        // SAFETY: names are given by synchronous code; no other state goes with them.
        let names = Lock(0)

        func tasks(limit: Cardinal = 16) -> ModelContextProtocol.Server.Tasks {
            ModelContextProtocol.Server.Tasks(
                longest: .seconds(60),
                poll: .milliseconds(500),
                limit: limit,
                now: { Time.Instant(secondsSinceUnixEpoch: self.seconds.withLock { $0 }) },
                unguessable: {
                    self.names.withLock { names in
                        names += 1
                        return "task-\(names)"
                    }
                }
            )
        }
    }

    static func tool(
        _ name: String,
        _ support: ModelContextProtocol.Tool.Execution.Support?,
        _ answer: @escaping ModelContextProtocol.Server.Tool.Answer
    ) -> ModelContextProtocol.Server.Tool {
        var tool = Fixture.tool(name, answer)
        tool.definition.execution = support.map { ModelContextProtocol.Tool.Execution(taskSupport: $0) }
        return tool
    }

    static func client(
        _ tools: [ModelContextProtocol.Server.Tool],
        _ tasks: ModelContextProtocol.Server.Tasks,
        capabilities: String = "{}"
    ) async throws -> Client {
        var server = Fixture.server(tools)
        server.tasks = tasks
        return try await Client(server, .`2025-11-25`, capabilities: capabilities)
    }

    @Test
    func `a call becomes a task whose result is fetched later`() async throws {
        let gate = Async.Gate()
        let tool = Self.tool("slow", .optional) { _, context throws(JSONRPC.Error) in
            await gate.wait()
            context.progress(1)
            return ModelContextProtocol.Tool.Call.Result(value: .object([("done", true)]))
        }
        let client = try await Self.client([tool], Watch().tasks())
        let created = try await client.call(1, "tools/call", #""name":"slow","task":{"ttl":90000}"#, meta: #""progressToken":"p""#)
        #expect(String(created.result.task.taskId) == "task-1")
        #expect(String(created.result.task.status) == "working")
        #expect(String(created.result.task.createdAt) == "2023-11-14T22:13:20.000Z")
        #expect(Int(created.result.task.ttl) == 60_000)
        #expect(Int(created.result.task.pollInterval) == 500)
        #expect(String(try await client.call(2, "tasks/get", #""taskId":"task-1""#).result.status) == "working")
        #expect(try await client.call(3, "tasks/list").result.tasks.array?.count == 1)
        client.ask(4, "tasks/result", #""taskId":"task-1""#)
        #expect(try await client.call(5, "ping").result.isObject)
        gate.open()
        let mark = "io.modelcontextprotocol/related-task"
        let progress = try await client.next()
        #expect(String(progress.method) == "notifications/progress")
        #expect(String(progress.params["_meta"][mark].taskId) == "task-1")
        var messages = [try await client.next(), try await client.next()]
        messages.sort { $0.id.isNull && !$1.id.isNull }
        #expect(String(messages[0].method) == "notifications/tasks/status")
        #expect(String(messages[0].params.status) == "completed")
        #expect(Bool(messages[1].result.structuredContent.done) == true)
        #expect(String(messages[1].result["_meta"][mark].taskId) == "task-1")
        #expect(Bool(try await client.call(6, "tasks/result", #""taskId":"task-1""#).result.structuredContent.done) == true)
        #expect(Int(try await client.call(7, "tasks/cancel", #""taskId":"task-1""#).error.code) == -32602)
    }

    @Test
    func `a task that asks waits for its result to be fetched, and then goes on`() async throws {
        let tool = Self.tool("ask", .required) { _, context throws(JSONRPC.Error) in
            ModelContextProtocol.Tool.Call.Result(value: .object([("root", .string(try await context.roots()[0].uri.value))]))
        }
        let client = try await Self.client([tool], Watch().tasks(), capabilities: #"{"roots":{}}"#)
        client.ask(1, "tools/call", #""name":"ask","task":{}"#)
        var messages = [try await client.next(), try await client.next()]
        messages.sort { $0.id.isNull && !$1.id.isNull }
        #expect(String(messages[0].params.status) == "input_required")
        #expect(String(messages[1].result.task.taskId) == "task-1")
        client.ask(2, "tasks/result", #""taskId":"task-1""#)
        let question = try await client.next()
        #expect(String(question.method) == "roots/list")
        #expect(String(question.params["_meta"]["io.modelcontextprotocol/related-task"].taskId) == "task-1")
        client.answer(question, #"{"roots":[{"uri":"file:///a"}]}"#)
        #expect(String(try await client.next().params.status) == "working")
        var last = [try await client.next(), try await client.next()]
        last.sort { $0.id.isNull && !$1.id.isNull }
        #expect(String(last[0].params.status) == "completed")
        #expect(String(last[1].result.structuredContent.root) == "file:///a")
    }

    @Test
    func `a task is cancelled and stays so`() async throws {
        let stopped = Async.Gate()
        let tool = Self.tool("wait", .optional) { _, _ in
            await withTaskCancellationHandler {
                await stopped.wait()
            } onCancel: {
                stopped.open()
            }
            return ModelContextProtocol.Tool.Call.Result(value: .object([]))
        }
        let client = try await Self.client([tool], Watch().tasks())
        _ = try await client.call(1, "tools/call", #""name":"wait","task":{}"#)
        client.ask(2, "tasks/cancel", #""taskId":"task-1""#)
        #expect(String(try await client.next().params.status) == "cancelled")
        #expect(String(try await client.next().result.status) == "cancelled")
        await stopped.wait()
        #expect(String(try await client.call(3, "tasks/get", #""taskId":"task-1""#).result.status) == "cancelled")
        #expect(try await client.call(4, "tasks/result", #""taskId":"task-1""#).error.isObject)
    }

    @Test
    func `a task that fails says why, and its result is what the call would have given`() async throws {
        let failing = Self.tool("fail", .optional) { _, _ in .failure("no") }
        let throwing = Self.tool("throw", .optional) { _, context throws(JSONRPC.Error) in
            _ = try await context.roots()
            return .failure("asked")
        }
        let client = try await Self.client([failing, throwing], Watch().tasks())
        for (id, name, task) in [(1, "fail", "task-1"), (3, "throw", "task-2")] {
            client.ask(id, "tools/call", #""name":"\#(name)","task":{}"#)
            var messages = [try await client.next(), try await client.next()]
            messages.sort { $0.id.isNull && !$1.id.isNull }
            #expect(String(messages[0].params.status) == "failed")
            #expect(String(messages[0].params.statusMessage)?.isEmpty == false)
            let result = try await client.call(id + 1, "tasks/result", #""taskId":"\#(task)""#)
            #expect(name == "fail" ? Bool(result.result.isError) == true : Int(result.error.code) == -32603)
        }
    }

    @Test
    func `a tool runs as a task only as it says`() async throws {
        let tools = [
            Self.tool("never", nil) { _, _ in .failure("never") },
            Self.tool("always", .required) { _, _ in .failure("always") },
        ]
        let client = try await Self.client(tools, Watch().tasks())
        #expect(Int(try await client.call(1, "tools/call", #""name":"never","task":{}"#).error.code) == -32601)
        #expect(Int(try await client.call(2, "tools/call", #""name":"always""#).error.code) == -32601)
        #expect(Bool(try await client.call(3, "tools/call", #""name":"never""#).result.isError) == true)
        #expect(Int(try await client.call(4, "tasks/get", #""taskId":"none""#).error.code) == -32602)
        let plain = try await Client(Fixture.server(tools), .`2025-11-25`)
        #expect(Bool(try await plain.call(1, "tools/call", #""name":"never","task":{}"#).result.isError) == true)
    }

    @Test
    func `a task is dropped when its time is over, and a client has only so many`() async throws {
        let gate = Async.Gate()
        defer { gate.open() }
        let tool = Self.tool("slow", .optional) { _, _ in
            await gate.wait()
            return .failure("late")
        }
        let watch = Watch()
        let client = try await Self.client([tool], watch.tasks(limit: 1))
        _ = try await client.call(1, "tools/call", #""name":"slow","task":{"ttl":1000}"#)
        #expect(Int(try await client.call(2, "tools/call", #""name":"slow","task":{}"#).error.code) == -32603)
        watch.seconds.withLock { $0 += 1 }
        client.ask(3, "tasks/get", #""taskId":"task-1""#)
        #expect(String(try await client.next().params.status) == "cancelled")
        #expect(Int(try await client.next().error.code) == -32602)
        #expect(String(try await client.call(4, "tools/call", #""name":"slow","task":{}"#).result.task.taskId) == "task-3")
    }

    @Test
    func `a clock outside the years 0000 to 9999 makes no task`() async throws {
        let watch = Watch()
        watch.seconds.withLock { $0 = 253_402_300_800 }
        let client = try await Self.client([Self.tool("quick", .optional) { _, _ in .failure("quick") }], watch.tasks())
        #expect(Int(try await client.call(1, "tools/call", #""name":"quick","task":{}"#).error.code) == -32603)
        #expect(try await client.call(2, "tasks/list").result.tasks.array?.isEmpty == true)
    }

    @Test
    func `a change the clock cannot date keeps the date last written`() async throws {
        let gate = Async.Gate()
        let tool = Self.tool("slow", .optional) { _, _ in
            await gate.wait()
            return .failure("late")
        }
        let watch = Watch()
        let client = try await Self.client([tool], watch.tasks())
        _ = try await client.call(1, "tools/call", #""name":"slow","task":{"ttl":1000}"#)
        watch.seconds.withLock { $0 = 253_402_300_800 }
        gate.open()
        let changed = try await client.next()
        #expect(String(changed.params.status) == "failed")
        #expect(String(changed.params.lastUpdatedAt) == "2023-11-14T22:13:20.000Z")
    }

    @Test
    func `a task of one client is not there for another`() async throws {
        var server = Fixture.server([Self.tool("quick", .optional) { _, _ in .failure("quick") }])
        server.tasks = Watch().tasks()
        let shared = ModelContextProtocol.Server.Instance(server)
        let one = try await Client(shared, .`2025-11-25`)
        let two = try await Client(shared, .`2025-11-25`)
        one.ask(1, "tools/call", #""name":"quick","task":{}"#)
        #expect(Int(try await two.call(1, "tasks/get", #""taskId":"task-1""#).error.code) == -32602)
        #expect(try await two.call(2, "tasks/list").result.tasks.array?.isEmpty == true)
    }

    @Test
    func `a client that no longer waits for a result leaves its task at work`() async throws {
        let gate = Async.Gate()
        let tool = Self.tool("slow", .required) { _, _ throws(JSONRPC.Error) in
            await gate.wait()
            return ModelContextProtocol.Tool.Call.Result(value: .object([("done", true)]))
        }
        let client = try await Self.client([tool], Watch().tasks())
        _ = try await client.call(1, "tools/call", #""name":"slow","task":{}"#)
        client.ask(2, "tasks/result", #""taskId":"task-1""#)
        #expect(try await client.call(3, "ping").result.isObject)
        client.connection.receive(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":2}}"#)
        #expect(String(try await client.call(4, "tasks/get", #""taskId":"task-1""#).result.status) == "working")
        gate.open()
        var result = try await client.call(5, "tasks/result", #""taskId":"task-1""#)
        while !result.method.isNull { result = try await client.next() }
        #expect(Int(result.id) == 5)
        #expect(Bool(result.result.structuredContent.done) == true)
    }
}
