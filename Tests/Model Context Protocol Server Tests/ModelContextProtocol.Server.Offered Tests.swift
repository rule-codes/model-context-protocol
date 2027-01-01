import IETF_RFC_6570
import IETF_RFC_6838
import JSON
import Model_Context_Protocol_Server
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `ModelContextProtocol.Server.Offered Tests` {

    static func server() throws -> ModelContextProtocol.Server {
        ModelContextProtocol.Server(
            info: ModelContextProtocol.Implementation(name: "offers", version: "1"),
            resources: [
                ModelContextProtocol.Server.Resource(
                    definition: ModelContextProtocol.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "note://one"), name: "one", mimeType: try IETF.RFC.`6838`.MediaType("text/plain"))
                ) { _ in "first" },
                ModelContextProtocol.Server.Resource(definition: ModelContextProtocol.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "note://two"), name: "two")) { _ in "second" },
                ModelContextProtocol.Server.Resource(definition: ModelContextProtocol.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "note://three"), name: "three")) { _ in "third" },
            ],
            templates: [
                try ModelContextProtocol.Server.Resource.Template(
                    try IETF.RFC.`6570`.Template("user://{name}/profile"),
                    name: "profile"
                ) { uri, values, _ in
                    guard let name = values["name"], name != "nobody" else { return nil }
                    return ModelContextProtocol.Resource.Read.Result(
                        contents: [ModelContextProtocol.Resource.Contents(uri: uri, body: .text("I am \(name)"))]
                    )
                }
            ],
            prompts: [
                ModelContextProtocol.Server.Prompt(
                    definition: ModelContextProtocol.Prompt(
                        name: "greet",
                        arguments: [
                            ModelContextProtocol.Prompt.Argument(name: "who", isRequired: true),
                            ModelContextProtocol.Prompt.Argument(name: "tone"),
                        ]
                    )
                ) { arguments, _ in
                    ModelContextProtocol.Prompt.Get.Result(
                        messages: [
                            ModelContextProtocol.Prompt.Message(
                                role: .user,
                                content: .text(ModelContextProtocol.Content.Text("Greet \(arguments["who"] ?? "")"))
                            )
                        ]
                    )
                }
            ],
            completions: [
                ModelContextProtocol.Server.Completion(of: "who", in: .prompt(name: "greet", title: nil)) { typed, chosen, _ in
                    ["ann", "anton", "bea"].filter { $0.hasPrefix(typed) && $0 != chosen["tone"] }
                },
                ModelContextProtocol.Server.Completion(of: "name", in: .resource(uri: "user://{name}/profile")) { _, _, _ in
                    (0..<150).map { "user\($0)" }
                },
            ],
            page: 2
        )
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `resources are listed in pages and read`(version: ModelContextProtocol.Version) async throws {
        let client = try await Client(try Self.server(), version)
        let first = try await client.call(1, "resources/list")
        #expect(first.result.resources.array?.map { String($0.name) } == ["one", "two"])
        let second = try await client.call(2, "resources/list", #""cursor":\#(first.result.nextCursor.serialize())"#)
        #expect(second.result.resources.array?.map { String($0.name) } == ["three"])
        #expect(second.result.nextCursor.isNull)
        let read = try await client.call(3, "resources/read", #""uri":"note://one""#)
        #expect(String(read.result.contents[0].text) == "first")
        #expect(String(read.result.contents[0].mimeType) == "text/plain")
        #expect((read.result.ttlMs.isNull) == version.initializes)
    }

    @Test(arguments: ["nonsense", "-1", "9", "3"])
    func `a cursor the server never gave is refused`(cursor: String) async throws {
        let client = try await Client(try Self.server(), .`2025-11-25`)
        let answer = try await client.call(1, "resources/list", #""cursor":"\#(cursor)""#)
        #expect(Int(answer.error.code) == -32602)
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `a template reads the resources its URIs name`(version: ModelContextProtocol.Version) async throws {
        let client = try await Client(try Self.server(), version)
        let list = try await client.call(1, "resources/templates/list")
        #expect(String(list.result.resourceTemplates[0].uriTemplate) == "user://{name}/profile")
        let read = try await client.call(2, "resources/read", #""uri":"user://zo%C3%AB/profile""#)
        #expect(String(read.result.contents[0].text) == "I am zoë")
        #expect(String(read.result.contents[0].uri) == "user://zo%C3%AB/profile")
    }

    @Test(arguments: ModelContextProtocol.Version.all, ["user://nobody/profile", "user://a/b/profile", "note://none", "not a uri"])
    func `a resource that is not there is an error with its URI`(version: ModelContextProtocol.Version, uri: String) async throws {
        let client = try await Client(try Self.server(), version)
        let read = try await client.call(1, "resources/read", #""uri":"\#(uri)""#)
        #expect(Int(read.error.code) == (version.initializes ? -32002 : -32602))
        #expect(String(read.error.data.uri) == uri)
    }

    @Test
    func `a template whose URIs can be read in two ways is refused when it is made`() throws {
        let template = try IETF.RFC.`6570`.Template("a://{one}{two}")
        #expect(throws: IETF.RFC.`6570`.Template.Matcher.Error.ambiguous) {
            _ = try ModelContextProtocol.Server.Resource.Template(template, name: "two ways") { _, _, _ in nil }
        }
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `a prompt is listed and filled in`(version: ModelContextProtocol.Version) async throws {
        let client = try await Client(try Self.server(), version)
        let list = try await client.call(1, "prompts/list")
        #expect(String(list.result.prompts[0].name) == "greet")
        #expect(Bool(list.result.prompts[0].arguments[0].required) == true)
        let filled = try await client.call(2, "prompts/get", #""name":"greet","arguments":{"who":"Ann"}"#)
        #expect(String(filled.result.messages[0].content.text) == "Greet Ann")
        #expect(String(filled.result.messages[0].role) == "user")
    }

    @Test(arguments: [#""name":"none""#, #""name":"greet""#, #""name":"greet","arguments":{"who":1}"#])
    func `a prompt that is unknown or not filled in is refused`(members: String) async throws {
        let client = try await Client(try Self.server(), .`2026-07-28`)
        let answer = try await client.call(1, "prompts/get", members)
        #expect(Int(answer.error.code) == -32602)
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `an argument is completed`(version: ModelContextProtocol.Version) async throws {
        let client = try await Client(try Self.server(), version)
        let prompt = try await client.call(
            1,
            "completion/complete",
            #""ref":{"type":"ref/prompt","name":"greet"},"argument":{"name":"who","value":"an"}"#
        )
        #expect(prompt.result.completion.values.array?.map { String($0) } == ["ann", "anton"])
        #expect(Bool(prompt.result.completion.hasMore) == false)
        let template = try await client.call(
            2,
            "completion/complete",
            #""ref":{"type":"ref/resource","uri":"user://{name}/profile"},"argument":{"name":"name","value":""}"#
        )
        #expect(template.result.completion.values.array?.count == 100)
        #expect(Int(template.result.completion.total) == 150)
        #expect(Bool(template.result.completion.hasMore) == true)
        let nothing = try await client.call(
            3,
            "completion/complete",
            #""ref":{"type":"ref/prompt","name":"greet"},"argument":{"name":"tone","value":""}"#
        )
        #expect(nothing.result.completion.values.array?.isEmpty == true)
        let unknown = try await client.call(
            4,
            "completion/complete",
            #""ref":{"type":"ref/prompt","name":"none"},"argument":{"name":"who","value":""}"#
        )
        #expect(Int(unknown.error.code) == -32602)
    }

    @Test
    func `arguments already chosen reach the completion`() async throws {
        let client = try await Client(try Self.server(), .`2025-06-18`)
        let answer = try await client.call(
            1,
            "completion/complete",
            #""ref":{"type":"ref/prompt","name":"greet"},"argument":{"name":"who","value":"an"},"context":{"arguments":{"tone":"ann"}}"#
        )
        #expect(answer.result.completion.values.array?.map { String($0) } == ["anton"])
    }

    @Test(
        arguments: ModelContextProtocol.Version.all,
        ["resources/list", "resources/read", "prompts/list", "completion/complete", "logging/setLevel", "tasks/list", "no/such"]
    )
    func `what a server of tools does not offer is no method`(version: ModelContextProtocol.Version, method: String) async throws {
        let client = try await Client(ModelContextProtocol.Server(name: "tools", version: "1", tools: []), version)
        let answer = try await client.call(1, method)
        #expect(Int(answer.error.code) == -32601)
    }

    @Test
    func `a server without tools does not say it has them`() async throws {
        let server = try Self.server()
        let line = try #require(
            await server.respond(
                to: #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"c","version":"1"}}}"#
            )
        )
        let capabilities = try JSON.parse(line).result.capabilities
        #expect(capabilities.tools.isNull)
        #expect(Bool(capabilities.resources.subscribe) == false)
        #expect(Bool(capabilities.prompts.listChanged) == false)
        #expect(capabilities.completions.isObject)
        #expect(capabilities.logging.isNull)
    }

    @Test
    func `a server is discovered`() async throws {
        let client = try await Client(try Self.server(), .`2026-07-28`)
        let answer = try await client.call(1, "server/discover")
        #expect(String(answer.result.resultType) == "complete")
        #expect(String(answer.result.supportedVersions[0]) == "2026-07-28")
        #expect(answer.result.supportedVersions.array?.count == 5)
        #expect(Bool(answer.result.capabilities.resources.subscribe) == true)
        #expect(String(answer.result["_meta"]["io.modelcontextprotocol/serverInfo"].name) == "offers")
    }

    @Test
    func `an unknown version is refused with the versions there are`() async throws {
        let server = try Self.server()
        let line = try #require(
            await server.respond(
                to: #"{"jsonrpc":"2.0","id":1,"method":"prompts/list","params":{"_meta":{"io.modelcontextprotocol/protocolVersion":"1900-01-01","io.modelcontextprotocol/clientCapabilities":{}}}}"#
            )
        )
        let error = try JSON.parse(line).error
        #expect(Int(error.code) == -32022)
        #expect(String(error.data.requested) == "1900-01-01")
        #expect(error.data.supported.array?.count == 5)
    }

    @Test(arguments: [
        #""io.modelcontextprotocol/protocolVersion":"2026-07-28""#,
        #""io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{},"io.modelcontextprotocol/logLevel":"loud""#,
    ])
    func `a request without what each request must carry is refused`(meta: String) async throws {
        let server = try Self.server()
        let line = try #require(
            await server.respond(to: #"{"jsonrpc":"2.0","id":1,"method":"prompts/list","params":{"_meta":{\#(meta)}}}"#)
        )
        #expect(Int(try JSON.parse(line).error.code) == -32602)
    }

    @Test
    func `a server of the newest revision alone names it to a client that shakes hands`() async throws {
        var server = try Self.server()
        server.versions = [.`2026-07-28`]
        let line = try #require(
            await server.respond(
                to: #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"c","version":"1"}}}"#
            )
        )
        let error = try JSON.parse(line).error
        #expect(Int(error.code) == -32022)
        #expect(String(error.message)?.contains("2026-07-28") == true)
        #expect(try JSON.parse(try #require(await server.respond(to: #"{"jsonrpc":"2.0","id":2,"method":"ping"}"#))).error.isObject)
    }

    @Test
    func `a batch is answered in the one revision that has it`() async throws {
        let lines = #"[{"jsonrpc":"2.0","id":1,"method":"ping"},{"jsonrpc":"2.0","method":"notifications/initialized"},{"jsonrpc":"2.0","id":2,"method":"no/such"},7]"#
        let old = try await Client(try Self.server(), .`2025-03-26`)
        old.connection.receive(lines)
        let answers = try #require(try await old.next().array)
        #expect(answers.count == 3)
        #expect(answers.contains { Int($0.id) == 1 && $0.result.isObject })
        #expect(answers.contains { Int($0.id) == 2 && Int($0.error.code) == -32601 })
        #expect(answers.contains { $0.id.isNull && Int($0.error.code) == -32600 })
        let new = try await Client(try Self.server(), .`2025-06-18`)
        new.connection.receive(lines)
        #expect(Int(try await new.next().error.code) == -32600)
    }

    @Test
    func `an argument of a resource without a template has no completion`() async throws {
        let client = try await Client(`ModelContextProtocol.Server.Connection Tests`.server([]), .`2025-11-25`)
        #expect(try await client.call(1, "completion/complete").error.isObject)
        var server = `ModelContextProtocol.Server.Connection Tests`.server([])
        server.completions = [ModelContextProtocol.Server.Completion(of: "who", in: .prompt(name: "none", title: nil)) { _, _, _ in ["Ann"] }]
        let offering = try await Client(server, .`2025-11-25`)
        func complete(_ id: Int, _ uri: String) async throws -> JSON {
            try await offering.call(id, "completion/complete", #""ref":{"type":"ref/resource","uri":"\#(uri)"},"argument":{"name":"who","value":"a"}"#)
        }
        #expect(try await complete(1, "note://one").result.completion.values.array?.isEmpty == true)
        #expect(Int(try await complete(2, "note://none").error.code) == -32002)
    }

    @Test
    func `the initialize of a batch is refused under its own id`() async throws {
        let client = try await Client(try Self.server(), .`2025-03-26`)
        client.connection.receive(#"[{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}},{"jsonrpc":"2.0","id":2,"method":"ping"}]"#)
        let answers = try #require(try await client.next().array)
        #expect(answers.contains { Int($0.id) == 1 && Int($0.error.code) == -32600 })
        #expect(answers.contains { Int($0.id) == 2 && $0.result.isObject })
    }

    @Test
    func `a template that comes later is told to the clients that know of resources`() async throws {
        let shared = ModelContextProtocol.Server.Instance(try Self.server())
        let client = try await Client(shared, .`2025-11-25`)
        let template = try ModelContextProtocol.Server.Resource.Template(try IETF.RFC.`6570`.Template("later://{id}"), name: "later") { _, _, _ in nil }
        shared.update { $0.templates.append(template) }
        #expect(String(try await client.next().method) == "notifications/resources/list_changed")
    }
}
