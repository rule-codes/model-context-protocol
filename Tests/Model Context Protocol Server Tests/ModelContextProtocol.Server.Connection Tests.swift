import Async_Promise
import IETF_RFC_3986
import JSON
import Model_Context_Protocol_Server
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `ModelContextProtocol.Server.Connection Tests` {

    static let empty: JSON = .object([("type", "object")])

    static func tool(
        _ name: String,
        _ answer: @escaping ModelContextProtocol.Server.Tool.Answer
    ) -> ModelContextProtocol.Server.Tool {
        ModelContextProtocol.Server.Tool(
            definition: ModelContextProtocol.Tool(name: name, inputSchema: .object(["type": .string("object")])),
            answer: answer
        )
    }

    static func server(
        _ tools: [ModelContextProtocol.Server.Tool],
        logs: Bool = false
    ) -> ModelContextProtocol.Server {
        ModelContextProtocol.Server(
            info: ModelContextProtocol.Implementation(name: "live", version: "1"),
            tools: tools,
            resources: [ModelContextProtocol.Server.Resource(definition: ModelContextProtocol.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "note://one"), name: "one")) { _ in "first" }],
            logs: logs
        )
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `progress is told where it is asked and only when it grows`(version: ModelContextProtocol.Version) async throws {
        let tool = Self.tool("steps") { _, context throws(JSONRPC.Error) in
            context.progress(1, of: 3)
            context.progress(1, of: 3)
            context.progress(3, of: 3, message: "done")
            return ModelContextProtocol.Tool.Call.Result(value: .object([]))
        }
        let client = try await Client(Self.server([tool]), version)
        client.ask(1, "tools/call", #""name":"steps""#, meta: #""progressToken":"p""#)
        let first = try await client.next()
        #expect(String(first.method) == "notifications/progress")
        #expect(String(first.params.progressToken) == "p")
        #expect(Int(first.params.progress) == 1)
        let second = try await client.next()
        #expect(Int(second.params.progress) == 3)
        #expect(Int(try await client.next().id) == 1)
        #expect(Int(try await client.call(2, "tools/call", #""name":"steps""#).id) == 2)
    }

    @Test(arguments: ModelContextProtocol.Version.handshakes)
    func `logs follow the level that was set`(version: ModelContextProtocol.Version) async throws {
        let tool = Self.tool("talk") { _, context throws(JSONRPC.Error) in
            context.log(.info, "quiet")
            context.log(.error, .object([("what", "loud")]), logger: "test")
            return ModelContextProtocol.Tool.Call.Result(value: .object([]))
        }
        let client = try await Client(Self.server([tool], logs: true), version)
        #expect(try await client.call(1, "logging/setLevel", #""level":"warning""#).result.isObject)
        client.ask(2, "tools/call", #""name":"talk""#)
        let message = try await client.next()
        #expect(String(message.method) == "notifications/message")
        #expect(String(message.params.level) == "error")
        #expect(String(message.params.logger) == "test")
        #expect(String(message.params.data.what) == "loud")
        #expect(Int(try await client.next().id) == 2)
        #expect(Int(try await client.call(3, "logging/setLevel", #""level":"loud""#).error.code) == -32602)
    }

    @Test
    func `a later revision logs only for the request that names a level`() async throws {
        let tool = Self.tool("talk") { _, context throws(JSONRPC.Error) in
            context.log(.info, "quiet")
            context.log(.critical, "loud")
            return ModelContextProtocol.Tool.Call.Result(value: .object([]))
        }
        let quiet = try await Client(Self.server([tool], logs: true), .`2026-07-28`)
        #expect(Int(try await quiet.call(1, "tools/call", #""name":"talk""#).id) == 1)
        let loud = try await Client(Self.server([tool], logs: true), .`2026-07-28`, level: "error")
        loud.ask(1, "tools/call", #""name":"talk""#)
        #expect(String(try await loud.next().params.data) == "loud")
        #expect(Int(try await loud.next().id) == 1)
        let unoffered = try await Client(Self.server([tool]), .`2026-07-28`, level: "debug")
        #expect(Int(try await unoffered.call(1, "tools/call", #""name":"talk""#).id) == 1)
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `a cancelled call stops and is not answered`(version: ModelContextProtocol.Version) async throws {
        let started = Async.Gate()
        let stopped = Async.Gate()
        let tool = Self.tool("wait") { _, context throws(JSONRPC.Error) in
            started.open()
            await withTaskCancellationHandler {
                await stopped.wait()
            } onCancel: {
                stopped.open()
            }
            context.progress(1)
            return ModelContextProtocol.Tool.Call.Result(value: .object([]))
        }
        let client = try await Client(Self.server([tool]), version)
        client.ask(1, "tools/call", #""name":"wait""#, meta: #""progressToken":1"#)
        await started.wait()
        client.connection.receive(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":77}}"#)
        #expect(!stopped.isOpen)
        client.connection.receive(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":1,"reason":"enough"}}"#)
        await stopped.wait()
        #expect(Int(try await client.call(2, "tools/list").id) == 2)
    }

    @Test
    func `calls run beside each other and one id is one call`() async throws {
        let gate = Async.Gate()
        let slow = Self.tool("slow") { _, _ in
            await gate.wait()
            return ModelContextProtocol.Tool.Call.Result(value: .object([]))
        }
        let client = try await Client(Self.server([slow]), .`2025-11-25`)
        client.ask(1, "tools/call", #""name":"slow""#)
        #expect(Int(try await client.call(1, "ping").error.code) == -32600)
        #expect(try await client.call(2, "ping").result.isObject)
        gate.open()
        #expect(Int(try await client.next().id) == 1)
    }

    @Test(arguments: ModelContextProtocol.Version.handshakes)
    func `a change of the lists and of a resource is told`(version: ModelContextProtocol.Version) async throws {
        let shared = ModelContextProtocol.Server.Instance(Self.server([]))
        let first = try await Client(shared, version)
        let second = try await Client(shared, version)
        #expect(try await first.call(1, "resources/subscribe", #""uri":"note://one""#).result.isObject)
        #expect(Int(try await first.call(2, "resources/subscribe", #""uri":"note://none""#).error.code) == -32002)
        shared.tell(ModelContextProtocol.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "note://one")))
        let updated = try await first.next()
        #expect(String(updated.method) == "notifications/resources/updated")
        #expect(String(updated.params.uri) == "note://one")
        shared.update { $0.resources.removeAll() }
        #expect(String(try await first.next().method) == "notifications/resources/list_changed")
        #expect(String(try await second.next().method) == "notifications/resources/list_changed")
        #expect(try await first.call(3, "resources/list").result.resources.array?.isEmpty == true)
        #expect(try await first.call(4, "resources/unsubscribe", #""uri":"note://one""#).result.isObject)
        shared.tell(ModelContextProtocol.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "note://one")))
        shared.update { $0.instructions = "no list changed" }
        #expect(Int(try await first.call(5, "resources/list").id) == 5)
    }

    @Test
    func `a tool that comes later is told to the clients that know of tools`() async throws {
        let shared = ModelContextProtocol.Server.Instance(Self.server([Self.tool("a") { _, _ in .failure("a") }]))
        let client = try await Client(shared, .`2025-11-25`)
        shared.update { $0.tools.append(Self.tool("b") { _, _ in .failure("b") }) }
        #expect(String(try await client.next().method) == "notifications/tools/list_changed")
        #expect(try await client.call(1, "tools/list").result.tools.array?.count == 2)
    }

    @Test
    func `a listener hears what it asked for, marked with its request`() async throws {
        let shared = ModelContextProtocol.Server.Instance(Self.server([Self.tool("a") { _, _ in .failure("a") }]))
        let client = try await Client(shared, .`2026-07-28`)
        client.ask(
            9,
            "subscriptions/listen",
            #""notifications":{"toolsListChanged":true,"promptsListChanged":true,"resourceSubscriptions":["note://one"]}"#
        )
        let mark = "io.modelcontextprotocol/subscriptionId"
        let acknowledged = try await client.next()
        #expect(String(acknowledged.method) == "notifications/subscriptions/acknowledged")
        #expect(Int(acknowledged.params["_meta"][mark]) == 9)
        #expect(Bool(acknowledged.params.notifications.toolsListChanged) == true)
        #expect(acknowledged.params.notifications.promptsListChanged.isNull)
        shared.update { $0.resources.removeAll() }
        shared.tell(ModelContextProtocol.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "note://two")))
        shared.tell(ModelContextProtocol.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "note://one")))
        let updated = try await client.next()
        #expect(String(updated.params.uri) == "note://one")
        #expect(Int(updated.params["_meta"][mark]) == 9)
        shared.update { $0.tools.removeAll() }
        #expect(String(try await client.next().method) == "notifications/tools/list_changed")
        shared.close()
        let cancelled = try await client.next()
        #expect(String(cancelled.method) == "notifications/cancelled")
        #expect(Int(cancelled.params.requestId) == 9)
        let end = try await client.next()
        #expect(Int(end.id) == 9)
        #expect(Int(end.result["_meta"][mark]) == 9)
    }

    @Test
    func `a listener that is cancelled hears nothing more`() async throws {
        let shared = ModelContextProtocol.Server.Instance(Self.server([]))
        let client = try await Client(shared, .`2026-07-28`)
        client.ask(9, "subscriptions/listen", #""notifications":{"resourcesListChanged":true}"#)
        _ = try await client.next()
        client.connection.receive(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":9}}"#)
        shared.update { $0.resources.removeAll() }
        #expect(Int(try await client.call(10, "resources/list").id) == 10)
    }

    @Test
    func `two clients at once keep their own subscriptions, levels and questions`() async throws {
        let shared = ModelContextProtocol.Server.Instance(
            Self.server(
                [
                    Self.tool("where") { _, context throws(JSONRPC.Error) in
                        let roots = try await context.roots()
                        context.log(.info, "found")
                        return ModelContextProtocol.Tool.Call.Result(value: .object([("root", .string(roots[0].uri.value))]))
                    }
                ],
                logs: true
            )
        )
        let one = try await Client(shared, .`2025-11-25`, capabilities: #"{"roots":{}}"#)
        let two = try await Client(shared, .`2025-06-18`, capabilities: #"{"roots":{}}"#)
        _ = try await one.call(1, "logging/setLevel", #""level":"error""#)
        one.ask(2, "tools/call", #""name":"where""#)
        two.ask(2, "tools/call", #""name":"where""#)
        let first = try await one.next()
        let second = try await two.next()
        two.answer(second, #"{"roots":[{"uri":"file:///two"}]}"#)
        #expect(String(try await two.next().method) == "notifications/message")
        #expect(String(try await two.next().result.structuredContent.root) == "file:///two")
        one.answer(first, #"{"roots":[{"uri":"file:///one"}]}"#)
        #expect(String(try await one.next().result.structuredContent.root) == "file:///one")
    }
}
