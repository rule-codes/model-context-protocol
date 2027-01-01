import Async_Promise
import IETF_RFC_3986
import IETF_RFC_8259
import JSON
import Lock
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing
import Time

@testable import Model_Context_Protocol_Server

@Suite(.hang)
struct `ModelContextProtocol.Server.Exchange Tests` {
    typealias MCP = ModelContextProtocol
    typealias Fixture = `ModelContextProtocol.Server.Connection Tests`
    typealias Asked = `ModelContextProtocol.Server.Context Tests`

    final class Heard: Sendable {
        // SAFETY: lines are told by synchronous code on any thread; no other state goes with them.
        private let lines = Lock<[String]>([])

        var all: [String] { lines.withLock { $0 } }

        func hear(_ line: String) { lines.withLock { $0.append(line) } }
    }

    static func exchange() -> MCP.Server.Exchange {
        let connection = MCP.Server.Connection(to: MCP.Server.Instance(Fixture.server([])), send: { _ in })
        return MCP.Server.Exchange(version: .`2025-11-25`, connection: connection, send: { _ in })
    }

    static func message(_ body: () async throws(JSONRPC.Error) -> Void) async -> String? {
        do throws(JSONRPC.Error) {
            try await body()
            return nil
        } catch {
            return error.message
        }
    }

    @Test
    func `a call that was cancelled before it ran is stopped as it starts, and asks nothing`() async {
        let exchange = Self.exchange()
        exchange.cancel()
        let stopped = Async.Gate()
        exchange.hold(
            _Concurrency::Task {
                await withTaskCancellationHandler {
                    await stopped.wait()
                } onCancel: {
                    stopped.open()
                }
            }
        )
        await stopped.wait()
        #expect(await Self.message { () throws(JSONRPC.Error) in _ = try await exchange.ask(MCP.Root.List()) } == "The request was cancelled")
    }

    @Test
    func `a handler without a call has nobody to ask`() async {
        let context = MCP.Server.Context(
            version: .`2025-11-25`,
            client: nil,
            capabilities: MCP.Capabilities.Client(roots: MCP.Capabilities.Roots()),
            meta: nil,
            exchange: nil
        )
        #expect(await Self.message { () throws(JSONRPC.Error) in _ = try await context.roots() } == "There is no client to ask")
    }

    @Test
    func `a listener first hears that it listens, then what changed meanwhile, then each change`() throws {
        let heard = Heard()
        let listener = MCP.Server.Listener(
            id: .string("1"),
            filter: MCP.Subscription.Filter(toolsListChanged: true),
            version: .`2026-07-28`,
            send: heard.hear
        )
        listener.tell(.prompts)
        listener.tell(.tools)
        #expect(heard.all.isEmpty)
        listener.acknowledge()
        listener.tell(.tools)
        let methods = try heard.all.map { String(try JSON.parse($0).method) }
        #expect(methods == ["notifications/subscriptions/acknowledged", "notifications/tools/list_changed", "notifications/tools/list_changed"])
    }

    @Test
    func `a task waits for input until its last question is answered, and keeps its lines for who fetches it`() throws {
        let told = Lock<[MCP.Task.Status]>([])
        let tasks = `ModelContextProtocol.Server.Tasks Tests`.Watch().tasks()
        let work = try MCP.Server.Work(tasks, timeToLive: nil) { task in told.withLock { $0.append(task.status) } }
        work.pause()
        work.pause()
        work.resume()
        #expect(told.withLock { $0 } == [.inputRequired])
        work.resume()
        #expect(told.withLock { $0 } == [.inputRequired, .working])
        let heard = Heard()
        let elsewhere = Heard()
        work.notify("zero", otherwise: elsewhere.hear)
        #expect(elsewhere.all == ["zero"])
        work.queue("one")
        work.queue("two")
        work.open(.string("1"), heard.hear)
        work.queue("three")
        #expect(heard.all == ["one", "two", "three"])
        work.close(.string("2"))
        work.queue("four")
        work.close(.string("1"))
        work.queue("five")
        #expect(heard.all == ["one", "two", "three", "four"])
    }

    @Test
    func `an hour is the time a task has when none is asked, and none is less than nothing`() throws {
        let tasks = MCP.Server.Tasks(now: { Time.Instant(secondsSinceUnixEpoch: 0) }, unguessable: { "a" })
        #expect(try MCP.Server.Work(tasks, timeToLive: nil, told: { _ in }).task.timeToLive == .seconds(3_600))
        let none = try MCP.Server.Work(tasks, timeToLive: .seconds(-1), told: { _ in })
        #expect(none.task.timeToLive == .zero)
        #expect(none.isExpired(at: Time.Instant(secondsSinceUnixEpoch: 0)))
        let one = try MCP.Server.Work(tasks, timeToLive: .seconds(1), told: { _ in })
        #expect(try !one.isExpired(at: Time.Instant(secondsSinceUnixEpoch: 0, nanosecondFraction: 999_999_999)))
        #expect(one.isExpired(at: Time.Instant(secondsSinceUnixEpoch: 1)))
        #expect(!one.isExpired(at: Time.Instant(secondsSinceUnixEpoch: .min)))
        #expect(one.isExpired(at: Time.Instant(secondsSinceUnixEpoch: .max)))
    }

    static let reask: [(MCP.Server.Tool, String, String)] = [
        (Fixture.tool("ask") { _, context throws(JSONRPC.Error) in .failure(try await context.sample(Asked.sampling, as: "k").model) }, #"{"action":"accept"}"#, "sampling/createMessage"),
        (Fixture.tool("ask") { _, context throws(JSONRPC.Error) in .failure(try await context.elicit(Asked.form, as: "k").action.rawValue) }, #"{"roots":[]}"#, "elicitation/create"),
        (Fixture.tool("ask") { _, context throws(JSONRPC.Error) in .failure("\(try await context.roots(as: "k").count)") }, #"{"action":"accept"}"#, "roots/list"),
    ]

    @Test(arguments: reask)
    func `an answer to another question is no answer, and the question is asked again`(
        tool: MCP.Server.Tool,
        answer: String,
        method: String
    ) async throws {
        let client = try await Client(Fixture.server([tool]), .`2026-07-28`, capabilities: #"{"sampling":{},"elicitation":{},"roots":{}}"#)
        let reply = try await client.call(1, "tools/call", #""name":"ask","inputResponses":{"k":\#(answer)}"#)
        #expect(String(reply.result.inputRequests.k.method) == method)
    }

    @Test
    func `a sample with tools is asked only of a client that takes them`() async throws {
        var question = Asked.sampling
        question.tools = []
        let sampling = question
        let tool = Fixture.tool("sample") { _, context throws(JSONRPC.Error) in .failure(try await context.sample(sampling).model) }
        let without = try await Client(Fixture.server([tool]), .`2026-07-28`, capabilities: #"{"sampling":{}}"#)
        let refused = try await without.call(1, "tools/call", #""name":"sample""#)
        #expect(refused.error.data.requiredCapabilities.sampling.tools.isObject)
        let with = try await Client(Fixture.server([tool]), .`2025-11-25`, capabilities: #"{"sampling":{"tools":{}}}"#)
        with.ask(1, "tools/call", #""name":"sample""#)
        with.answer(try await with.next(), Asked.sampled)
        #expect(String(try await with.next().result.structuredContent.error) == "m")
    }

    @Test
    func `a client that makes a task of the question has not answered it`() async throws {
        let client = try await Client(Fixture.server([Asked.interview]), .`2025-11-25`, capabilities: #"{"elicitation":{}}"#)
        client.ask(1, "tools/call", #""name":"interview""#)
        client.answer(
            try await client.next(),
            #"{"task":{"taskId":"1","status":"working","createdAt":"2025-11-25T10:30:00Z","lastUpdatedAt":"2025-11-25T10:30:00Z","ttl":null}}"#
        )
        #expect(String(try await client.next().error.message) == "The client did not answer the question")
    }

    @Test
    func `what the revision of the client does not have is not told`() async throws {
        let tool = Fixture.tool("tell") { _, context in
            context.complete(elicitation: "e")
            return .failure("told")
        }
        let client = try await Client(Fixture.server([tool]), .`2025-06-18`)
        #expect(Int(try await client.call(1, "tools/call", #""name":"tell""#).id) == 1)
    }
}

extension `ModelContextProtocol.Server.Exchange Tests` {
    @Test
    func `a failed task says the first text of its result`() async throws {
        let tool = `ModelContextProtocol.Server.Tasks Tests`.tool("fail", .optional) { _, _ in
            let image = MCP.Content.resource(MCP.Content.Embedded(resource: MCP.Resource.Contents(uri: .init(unchecked: "note://a"), body: .text("b"))))
            return MCP.Tool.Call.Result(content: [image, .text(MCP.Content.Text("why")), .text(MCP.Content.Text("more"))], isError: true)
        }
        let client = try await `ModelContextProtocol.Server.Tasks Tests`.client([tool], `ModelContextProtocol.Server.Tasks Tests`.Watch().tasks())
        client.ask(1, "tools/call", #""name":"fail","task":{}"#)
        var messages = [try await client.next(), try await client.next()]
        messages.sort { $0.id.isNull && !$1.id.isNull }
        #expect(String(messages[0].params.statusMessage) == "why")
    }

    @Test
    func `a server that no longer makes tasks still lists those there were`() async throws {
        var server = Fixture.server([])
        server.tasks = `ModelContextProtocol.Server.Tasks Tests`.Watch().tasks()
        let shared = MCP.Server.Instance(server)
        let client = try await Client(shared, .`2025-11-25`)
        shared.update { $0.tasks = nil }
        #expect(try await client.call(1, "tasks/list").result.tasks.array?.isEmpty == true)
    }

    @Test(arguments: ["sampling/createMessage", "notifications/initialized", "roots/list"])
    func `a request that is the server's own to make is no method of it`(method: String) async throws {
        let client = try await Client(Fixture.server([]), .`2025-11-25`)
        #expect(Int(try await client.call(1, method).error.code) == -32601)
    }

    @Test
    func `a read without a uri, and an initialize without a version, lack something`() async throws {
        let client = try await Client(Fixture.server([]), .`2025-11-25`)
        #expect(String(try await client.call(1, "resources/read").error.message) == "missing uri")
        client.connection.receive(#"{"jsonrpc":"2.0","id":2,"method":"initialize"}"#)
        #expect(String(try await client.next().error.message) == "missing protocolVersion")
    }

    @Test
    func `an answer that is no JSON-RPC and a batch of news alone get no answer`() async throws {
        let client = try await Client(Fixture.server([]), .`2025-03-26`)
        client.connection.receive(#"{"jsonrpc":"2.0","id":1}"#)
        client.connection.receive(#"[{"jsonrpc":"2.0","method":"notifications/initialized"}]"#)
        client.connection.receive(#"[{"jsonrpc":"2.0","method":"initialize"}]"#)
        let refused = try await client.next()
        #expect(refused.array?.count == 1)
        #expect(refused[0].id.isNull)
        #expect(Int(refused[0].error.code) == -32600)
        client.connection.receive("[7]")
        #expect(try await client.next().array?.count == 1)
    }

    @Test
    func `one line at a time no batch is taken, for no revision was agreed`() async throws {
        let line = try #require(await Fixture.server([]).respond(to: #"[{"jsonrpc":"2.0","id":1,"method":"ping"}]"#))
        #expect(Int(try JSON.parse(line).error.code) == -32600)
    }

    @Test
    func `a value that is no object is told as text alone`() {
        #expect(MCP.Tool.Call.Result(value: .array(["a"])).structuredContent == nil)
        #expect(MCP.Tool.Call.Result(value: .object([("a", "b")])).structuredContent == ["a": "b"])
    }
}

extension `ModelContextProtocol.Server.Exchange Tests` {
    struct Unwritable: JSON.Coded, Sendable {
        struct Coder: JSON.Coding {
            typealias Input = JSON.Span.Stream
            typealias Output = Unwritable
            typealias Failure = JSON.Error

            var shape: JSON.Shape { .object([]) }

            func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Unwritable { Unwritable() }

            func serialize(_ output: borrowing Unwritable, into buffer: inout Buffer) throws(JSON.Error) { _ = try JSON.parse("{") }
        }

        static var coder: Coder { Coder() }
    }

    enum Failure: Swift.Error { case tired }

    static func typed(_ call: @escaping @Sendable (MCP.Server.Empty) async throws(Failure) -> Unwritable) -> MCP.Server.Tool {
        MCP.Server.Tool(name: "typed", description: "", input: MCP.Server.Empty.self, environment: .unmodified, call: call)
    }

    @Test
    func `a tool that throws, or whose answer cannot be written, fails with the reason`() async {
        let thrown = await Self.typed { (_: MCP.Server.Empty) throws(Failure) in throw .tired }.call(.object([]))
        #expect(thrown.structuredContent == ["error": "tired"])
        let unwritten = await Self.typed { (_: MCP.Server.Empty) throws(Failure) in Unwritable() }.call(.object([]))
        #expect(unwritten.isError == true)
        #expect(unwritten.structuredContent?["error"]?.string?.hasPrefix("invalid output: ") == true)
    }
}
