import Async_Promise
import IETF_RFC_3986
import JSON
import Model_Context_Protocol_Server
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `ModelContextProtocol.Server.Context Tests` {

    typealias Fixture = `ModelContextProtocol.Server.Connection Tests`

    static let form = ModelContextProtocol.Elicitation.Create(
        message: "Who?",
        mode: .form(ModelContextProtocol.Elicitation.Schema(properties: ["name": ModelContextProtocol.Elicitation.Property(kind: .string())]))
    )

    static let sampling = ModelContextProtocol.Sampling.CreateMessage(
        messages: [
            ModelContextProtocol.Sampling.Message(role: .user, content: .block(.content(.text(ModelContextProtocol.Content.Text("Say hi")))))
        ],
        maxTokens: 10
    )

    static let sampled = #"{"role":"assistant","content":{"type":"text","text":"hi"},"model":"m"}"#

    static func action(
        _ context: ModelContextProtocol.Server.Context,
        _ key: String
    ) async -> Result<ModelContextProtocol.Elicitation.Action, JSONRPC.Error> {
        do throws(JSONRPC.Error) {
            return .success(try await context.elicit(form, as: key).action)
        } catch {
            return .failure(error)
        }
    }

    static let interview = Fixture.tool("interview") { _, context throws(JSONRPC.Error) in
        let who = try await context.elicit(form)
        guard who.action == .accept else { return .failure("no name") }
        let reply = try await context.sample(sampling)
        return ModelContextProtocol.Tool.Call.Result(
            value: .object([("name", JSON(who.content?["name"] ?? .null)), ("model", .string(reply.model))])
        )
    }

    @Test(arguments: ModelContextProtocol.Version.handshakes.filter { $0 >= .`2025-06-18` })
    func `a call asks the client while it runs`(version: ModelContextProtocol.Version) async throws {
        let client = try await Client(Fixture.server([Self.interview]), version, capabilities: #"{"sampling":{},"elicitation":{}}"#)
        client.ask(1, "tools/call", #""name":"interview""#)
        let elicitation = try await client.next()
        #expect(String(elicitation.method) == "elicitation/create")
        #expect(String(elicitation.params.message) == "Who?")
        client.answer(elicitation, #"{"action":"accept","content":{"name":"Ann"}}"#)
        let sampling = try await client.next()
        #expect(String(sampling.method) == "sampling/createMessage")
        #expect(sampling.id != elicitation.id)
        client.answer(sampling, Self.sampled)
        let result = try await client.next()
        #expect(Int(result.id) == 1)
        #expect(String(result.result.structuredContent.name) == "Ann")
        #expect(String(result.result.structuredContent.model) == "m")
    }

    @Test
    func `in the newest revision a call ends with its questions and the retry carries the answers`() async throws {
        let client = try await Client(Fixture.server([Self.interview]), .`2026-07-28`, capabilities: #"{"sampling":{},"elicitation":{}}"#)
        let first = try await client.call(1, "tools/call", #""name":"interview""#)
        #expect(String(first.result.resultType) == "input_required")
        let question = try #require(first.result.inputRequests.object?.first)
        #expect(String(question.value.method) == "elicitation/create")
        let second = try await client.call(
            2,
            "tools/call",
            #""name":"interview","requestState":\#(first.result.requestState.serialize()),"inputResponses":{"\#(question.key)":{"action":"accept","content":{"name":"Ann"}}}"#
        )
        #expect(String(second.result.resultType) == "input_required")
        let next = try #require(second.result.inputRequests.object)
        #expect(next.count == 1)
        #expect(String(next[0].value.method) == "sampling/createMessage")
        let third = try await client.call(
            3,
            "tools/call",
            #""name":"interview","requestState":\#(second.result.requestState.serialize()),"inputResponses":{"\#(next[0].key)":\#(Self.sampled)}"#
        )
        #expect(String(third.result.resultType) == "complete")
        #expect(String(third.result.structuredContent.name) == "Ann")
        #expect(String(third.result.structuredContent.model) == "m")
    }

    @Test
    func `questions asked beside each other are sent together under their own names`() async throws {
        let tool = Fixture.tool("both") { _, context throws(JSONRPC.Error) in
            async let one = Self.action(context, "one")
            async let two = Self.action(context, "two")
            let actions = (try await one.get(), try await two.get())
            return ModelContextProtocol.Tool.Call.Result(
                value: .object([("both", JSON(booleanLiteral: actions == (.accept, .decline)))])
            )
        }
        let client = try await Client(Fixture.server([tool]), .`2026-07-28`, capabilities: #"{"elicitation":{"form":{}}}"#)
        let first = try await client.call(1, "tools/call", #""name":"both""#)
        #expect(Set(first.result.inputRequests.object?.map { $0.key } ?? []) == ["one", "two"])
        let second = try await client.call(
            2,
            "tools/call",
            #""name":"both","inputResponses":{"one":{"action":"accept"},"two":{"action":"decline"},"three":{"action":"cancel"}}"#
        )
        #expect(Bool(second.result.structuredContent.both) == true)
    }

    @Test(arguments: [#""requestState":"nonsense""#, #""requestState":7"#, #""requestState":"[1]""#, #""inputResponses":[]"#])
    func `answers that cannot be read are refused`(members: String) async throws {
        let client = try await Client(Fixture.server([Self.interview]), .`2026-07-28`, capabilities: #"{"elicitation":{}}"#)
        let answer = try await client.call(1, "tools/call", #""name":"interview",\#(members)"#)
        #expect(Int(answer.error.code) == -32602)
    }

    @Test
    func `what the client keeps is sealed, and good for its own request only`() async throws {
        var server = Fixture.server([Self.interview, Fixture.tool("other", { _, _ in .failure("other") })])
        server.seal = ModelContextProtocol.Server.Seal(
            close: { "sealed:\($0)" },
            open: { $0.hasPrefix("sealed:") ? String($0.dropFirst(7)) : nil }
        )
        let client = try await Client(server, .`2026-07-28`, capabilities: #"{"elicitation":{}}"#)
        let first = try await client.call(1, "tools/call", #""name":"interview""#)
        let kept = first.result.requestState.serialize()
        #expect(kept.hasPrefix(#""sealed:"#))
        #expect(String(try await client.call(2, "tools/call", #""name":"interview","requestState":\#(kept)"#).result.resultType) == "input_required")
        #expect(Int(try await client.call(3, "tools/call", #""name":"other","requestState":\#(kept)"#).error.code) == -32602)
        let broken = kept.replacing("sealed", with: "broken")
        #expect(Int(try await client.call(4, "tools/call", #""name":"interview","requestState":\#(broken)"#).error.code) == -32602)
    }

    @Test
    func `a prompt and a resource can ask too`() async throws {
        let server = ModelContextProtocol.Server(
            info: ModelContextProtocol.Implementation(name: "asks", version: "1"),
            resources: [
                ModelContextProtocol.Server.Resource(definition: ModelContextProtocol.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "root://first"), name: "first")) { context throws(JSONRPC.Error) in
                    try await context.roots()[0].uri.value
                }
            ],
            prompts: [
                ModelContextProtocol.Server.Prompt(definition: ModelContextProtocol.Prompt(name: "root")) { _, context throws(JSONRPC.Error) in
                    ModelContextProtocol.Prompt.Get.Result(description: try await context.roots()[0].uri.value, messages: [])
                }
            ]
        )
        let client = try await Client(server, .`2026-07-28`, capabilities: #"{"roots":{}}"#)
        for (id, method, name) in [(1, "resources/read", #""uri":"root://first""#), (3, "prompts/get", #""name":"root""#)] {
            let first = try await client.call(id, method, name)
            let key = try #require(first.result.inputRequests.object?.first?.key)
            let second = try await client.call(id + 1, method, #"\#(name),"inputResponses":{"\#(key)":{"roots":[{"uri":"file:///a"}]}}"#)
            #expect(second.serialize().contains("file:///a"))
        }
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `a client that cannot answer is not asked`(version: ModelContextProtocol.Version) async throws {
        let tools = [
            Fixture.tool("sample") { _, context throws(JSONRPC.Error) in
                _ = try await context.sample(Self.sampling)
                return .failure("asked")
            },
            Fixture.tool("roots") { _, context throws(JSONRPC.Error) in
                _ = try await context.roots()
                return .failure("asked")
            },
            Fixture.tool("form") { _, context throws(JSONRPC.Error) in
                _ = try await context.elicit(Self.form)
                return .failure("asked")
            },
            Fixture.tool("url") { _, context throws(JSONRPC.Error) in
                _ = try await context.elicit(
                    ModelContextProtocol.Elicitation.Create(message: "Go", mode: .url("https://a.example", elicitationID: "e"))
                )
                return .failure("asked")
            },
        ]
        let client = try await Client(Fixture.server(tools), version, capabilities: "{}")
        for (id, name) in ["sample", "roots", "form", "url"].enumerated() {
            let answer = try await client.call(id, "tools/call", #""name":"\#(name)""#)
            #expect(Int(answer.error.code) == (version.initializes ? -32603 : -32021))
            #expect(answer.error.data.requiredCapabilities.isObject != version.initializes)
        }
        let formless = try await Client(Fixture.server(tools), version, capabilities: #"{"elicitation":{"url":{}}}"#)
        #expect(try await formless.call(1, "tools/call", #""name":"form""#).error.isObject)
    }

    @Test
    func `a client that refuses the question makes the call an error`() async throws {
        let client = try await Client(Fixture.server([Self.interview]), .`2025-11-25`, capabilities: #"{"elicitation":{}}"#)
        client.ask(1, "tools/call", #""name":"interview""#)
        let question = try await client.next()
        client.connection.receive(#"{"jsonrpc":"2.0","id":\#(question.id.serialize()),"error":{"code":-1,"message":"never"}}"#)
        let answer = try await client.next()
        #expect(Int(answer.error.code) == -1)
        #expect(String(answer.error.message) == "never")
    }

    @Test
    func `a cancelled call takes its question back`() async throws {
        let client = try await Client(Fixture.server([Self.interview]), .`2025-11-25`, capabilities: #"{"elicitation":{}}"#)
        client.ask(1, "tools/call", #""name":"interview""#)
        let question = try await client.next()
        client.connection.receive(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":1}}"#)
        let back = try await client.next()
        #expect(String(back.method) == "notifications/cancelled")
        #expect(back.params.requestId == question.id)
        #expect(try await client.call(2, "ping").result.isObject)
    }

    @Test
    func `a client that goes away ends the call that waits for it`() async throws {
        let ended = Async.Promise<String>()
        let tool = Fixture.tool("ask") { _, context throws(JSONRPC.Error) in
            do throws(JSONRPC.Error) {
                _ = try await context.roots()
            } catch {
                ended.fulfill(error.message)
                throw error
            }
            return .failure("answered")
        }
        let client = try await Client(Fixture.server([tool]), .`2025-11-25`, capabilities: #"{"roots":{}}"#)
        client.ask(1, "tools/call", #""name":"ask""#)
        _ = try await client.next()
        client.connection.close()
        #expect(await ended.value() == "There is no client to ask")
    }

    @Test
    func `a link that was followed is told as done`() async throws {
        let tool = Fixture.tool("link") { _, context throws(JSONRPC.Error) in
            let answer = try await context.elicit(
                ModelContextProtocol.Elicitation.Create(message: "Go", mode: .url("https://a.example", elicitationID: "e"))
            )
            context.complete(elicitation: "e")
            return .failure(answer.action.rawValue)
        }
        let client = try await Client(Fixture.server([tool]), .`2025-11-25`, capabilities: #"{"elicitation":{"url":{}}}"#)
        client.ask(1, "tools/call", #""name":"link""#)
        let question = try await client.next()
        #expect(String(question.params.elicitationId) == "e")
        client.answer(question, #"{"action":"accept"}"#)
        let done = try await client.next()
        #expect(String(done.method) == "notifications/elicitation/complete")
        #expect(Int(try await client.next().id) == 1)
    }

    @Test
    func `one line at a time there is nobody to ask`() async throws {
        let server = Fixture.server([Self.interview])
        let line = try #require(
            await server.respond(to: #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"interview"}}"#)
        )
        #expect(try JSON.parse(line).error.isObject)
        let result = await Self.interview.call(.object([]))
        #expect(result.isError == true)
    }

    @Test
    func `every answer so far is kept until the last question is answered`() async throws {
        let tool = Fixture.tool("three") { _, context throws(JSONRPC.Error) in
            for key in ["b", "a", "c"] {
                guard try await context.elicit(Self.form, as: key).action == .accept else { return .failure(key) }
            }
            return ModelContextProtocol.Tool.Call.Result(value: .object([("done", true)]))
        }
        let client = try await Client(Fixture.server([tool]), .`2026-07-28`, capabilities: #"{"elicitation":{}}"#)
        var answer = try await client.call(1, "tools/call", #""name":"three""#)
        for (id, key) in [(2, "b"), (3, "a"), (4, "c")] {
            #expect(answer.result.inputRequests.object?.map { $0.key } == [key])
            answer = try await client.call(
                id,
                "tools/call",
                #""name":"three","requestState":\#(answer.result.requestState.serialize()),"inputResponses":{"\#(key)":{"action":"accept"}}"#
            )
        }
        #expect(Bool(answer.result.structuredContent.done) == true)
    }
}
