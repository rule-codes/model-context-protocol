import IETF_RFC_8259
import JSON
import JSON_RPC
import Model_Context_Protocol
import Testing

@Suite
struct `ModelContextProtocol.Writer Tests` {
    typealias MCP = ModelContextProtocol
    typealias Value = IETF.RFC.`8259`.Value
    typealias Fixture = `ModelContextProtocol.Reader Tests`

    struct Whole: Sendable, CustomTestStringConvertible {
        let testDescription: String
        let what: String?
        let versions: [MCP.Version]
        let text: String
        let read: @Sendable (Value, MCP.Version) throws -> Void
        let write: @Sendable (Value, MCP.Version, MCP.Version) throws -> Value
    }

    static func whole<T: MCP.Representable>(
        _: T.Type,
        _ versions: [MCP.Version],
        _ what: String?,
        _ text: String
    ) -> Whole {
        Whole(
            testDescription: "\(T.self)",
            what: what,
            versions: versions,
            text: text,
            read: { value, version in _ = try T(value, in: version) },
            write: { value, from, to in try T(value, in: from).value(in: to) }
        )
    }

    static func whole<T: MCP.Representable>(_ type: T.Type, _ versions: [MCP.Version], _ text: String) -> Whole { whole(type, versions, nil, text) }

    static func whole<T: MCP.Representable>(_ type: T.Type, _ text: String) -> Whole { whole(type, MCP.Version.all, nil, text) }

    static func since(_ first: MCP.Version) -> [MCP.Version] { MCP.Version.all.filter { $0 >= first } }

    static let meta = #""_meta":{"a":1}"#
    static let icons = #""icons":[{"src":"https://a.b/c","mimeType":"image/png","sizes":["48x48"],"theme":"dark"}]"#
    static let annotations = #""annotations":{"audience":["user","assistant"],"priority":0.5,"lastModified":"2025-01-12T15:00:58Z"}"#
    static let said = #"{"type":"text","text":"hi",\#(annotations),\#(meta)}"#
    static let party = #"{"name":"n","version":"1","title":"T","description":"D","websiteUrl":"https://a.b",\#(icons)}"#
    static let tool =
        #"{"name":"t","title":"T","description":"D","inputSchema":{"type":"object"},"outputSchema":{"type":"object"},"annotations":{"title":"A","readOnlyHint":true,"destructiveHint":false,"idempotentHint":true,"openWorldHint":false},\#(icons),"execution":{"taskSupport":"optional"},\#(meta)}"#
    static let done = #""resultType":"complete",\#(meta)"#
    static let kept = #""nextCursor":"c","ttlMs":5,"cacheScope":"public",\#(done)"#
    static let task = #""taskId":"1","status":"working","statusMessage":"m","createdAt":"2025-11-25T10:30:00Z","lastUpdatedAt":"2025-11-25T10:31:00Z","ttl":60000,"pollInterval":500,\#(meta)"#
    static let offered =
        #"{"experimental":{"a":{}},"extensions":{"b":{}},"logging":{},"completions":{},"prompts":{"listChanged":true},"resources":{"subscribe":true,"listChanged":true},"tools":{"listChanged":true},"tasks":{"list":{}}}"#
    static let taken = #"{"experimental":{"a":{}},"extensions":{"b":{}},"roots":{"listChanged":true},"sampling":{"context":{},"tools":{}},"elicitation":{"form":{},"url":{}},"tasks":{"list":{}}}"#
    static let retry = #""inputResponses":{"r":{"action":"accept","content":{"a":"b"}},"s":{"roots":[{"uri":"file:///a"}]}},"requestState":"s""#

    static let parties: [Whole] = [
        whole(MCP.Implementation.self, party),
        whole(MCP.Icon.self, since("2025-11-25"), #"{"src":"https://a.b/c","mimeType":"image/png","sizes":["48x48"],"theme":"dark"}"#),
        whole(MCP.Capabilities.Server.self, offered),
        whole(MCP.Capabilities.Client.self, taken),
        whole(MCP.Capabilities.Missing.self, since("2026-07-28"), "Missing", #"{"requiredCapabilities":\#(taken)}"#),
        whole(MCP.Initialize.self, #"{"protocolVersion":"2025-06-18","capabilities":\#(taken),"clientInfo":\#(party),\#(meta)}"#),
        whole(MCP.Initialize.Result.self, #"{"protocolVersion":"2025-06-18","capabilities":\#(offered),"serverInfo":\#(party),"instructions":"i",\#(done)}"#),
        whole(MCP.Initialized.self, "{\(meta)}"),
        whole(MCP.Ping.self, "{\(meta)}"),
        whole(MCP.Empty.self, "{\(done)}"),
        whole(MCP.Discover.self, "{\(meta)}"),
        whole(
            MCP.Discover.Result.self,
            since("2026-07-28"),
            "Result",
            #"{"supportedVersions":["2026-07-28"],"capabilities":\#(offered),"instructions":"i","ttlMs":5,"cacheScope":"public",\#(done)}"#
        ),
        whole(MCP.Version.Unsupported.self, since("2026-07-28"), "Unsupported", #"{"supported":["2025-11-25"],"requested":"1999-01-01"}"#),
        whole(
            MCP.Meta.self,
            #"{"progressToken":7,"io.modelcontextprotocol/related-task":{"taskId":"1"},"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientInfo":{"name":"c","version":"1"},"io.modelcontextprotocol/serverInfo":{"name":"s","version":"1"},"io.modelcontextprotocol/clientCapabilities":{},"io.modelcontextprotocol/logLevel":"info","io.modelcontextprotocol/subscriptionId":"s","a":1}"#
        ),
        whole(MCP.Progress.self, #"{"progressToken":"p","progress":0.5,"total":1.5,"message":"m",\#(meta)}"#),
        whole(MCP.Cancellation.self, #"{"requestId":1,"reason":"r",\#(meta)}"#),
        whole(MCP.Logging.Message.self, #"{"level":"alert","logger":"l","data":[1],\#(meta)}"#),
        whole(MCP.Logging.SetLevel.self, #"{"level":"alert",\#(meta)}"#),
    ]

    static let offers: [Whole] = [
        whole(MCP.Content.Text.self, #"{"text":"hi",\#(annotations),\#(meta)}"#),
        whole(MCP.Content.Media.self, #"{"data":"AA==","mimeType":"image/png",\#(annotations),\#(meta)}"#),
        whole(MCP.Content.Embedded.self, #"{"resource":{"uri":"note://a","mimeType":"text/plain","text":"b",\#(meta)},\#(annotations),\#(meta)}"#),
        whole(MCP.Resource.Contents.self, #"{"uri":"note://a","mimeType":"image/png","blob":"AA==",\#(meta)}"#),
        whole(MCP.Content.self, since("2025-03-26"), "audio content", #"{"type":"audio","data":"AA==","mimeType":"audio/wav"}"#),
        whole(MCP.Content.self, since("2025-06-18"), "a resource link", #"{"type":"resource_link","uri":"note://a","name":"a"}"#),
        whole(MCP.Tool.self, tool),
        whole(MCP.Tool.Annotations.self, since("2025-03-26"), #"{"title":"A","readOnlyHint":true,"destructiveHint":false,"idempotentHint":true,"openWorldHint":false}"#),
        whole(MCP.Tool.List.self, #"{"cursor":"c",\#(meta)}"#),
        whole(MCP.Tool.List.Result.self, #"{"tools":[\#(tool)],\#(kept)}"#),
        whole(MCP.Tool.ListChanged.self, "{\(meta)}"),
        whole(MCP.Tool.Call.self, #"{"name":"t","arguments":{"a":1},\#(retry),\#(meta)}"#),
        whole(MCP.Tool.Call.Result.self, #"{"content":[\#(said)],"structuredContent":{"a":1},"isError":true,\#(done)}"#),
        whole(
            MCP.Resource.self,
            #"{"uri":"note://a","name":"n","title":"T","description":"D","mimeType":"text/plain",\#(annotations),"size":3,\#(icons),\#(meta)}"#
        ),
        whole(MCP.Resource.List.self, #"{"cursor":"c",\#(meta)}"#),
        whole(MCP.Resource.List.Result.self, #"{"resources":[{"uri":"note://a","name":"n"}],\#(kept)}"#),
        whole(MCP.Resource.ListChanged.self, "{\(meta)}"),
        whole(MCP.Resource.Read.self, #"{"uri":"note://a",\#(retry),\#(meta)}"#),
        whole(MCP.Resource.Read.Result.self, #"{"contents":[{"uri":"note://a","text":"b"}],"ttlMs":5,"cacheScope":"public",\#(done)}"#),
        whole(MCP.Resource.Subscribe.self, #"{"uri":"note://a",\#(meta)}"#),
        whole(MCP.Resource.Unsubscribe.self, #"{"uri":"note://a",\#(meta)}"#),
        whole(MCP.Resource.Updated.self, #"{"uri":"note://a",\#(meta)}"#),
        whole(
            MCP.Resource.Template.self,
            #"{"uriTemplate":"note://{a}","name":"n","title":"T","description":"D","mimeType":"text/plain",\#(annotations),\#(icons),\#(meta)}"#
        ),
        whole(MCP.Resource.Template.List.self, #"{"cursor":"c",\#(meta)}"#),
        whole(MCP.Resource.Template.List.Result.self, #"{"resourceTemplates":[{"uriTemplate":"note://{a}","name":"n"}],\#(kept)}"#),
        whole(MCP.Prompt.self, #"{"name":"p","title":"T","description":"D","arguments":[{"name":"a","title":"A","description":"D","required":true}],\#(icons),\#(meta)}"#),
        whole(MCP.Prompt.List.self, #"{"cursor":"c",\#(meta)}"#),
        whole(MCP.Prompt.List.Result.self, #"{"prompts":[{"name":"p"}],\#(kept)}"#),
        whole(MCP.Prompt.ListChanged.self, "{\(meta)}"),
        whole(MCP.Prompt.Get.self, #"{"name":"p","arguments":{"a":"b"},\#(retry),\#(meta)}"#),
        whole(MCP.Prompt.Get.Result.self, #"{"description":"D","messages":[{"role":"user","content":\#(said)}],\#(done)}"#),
        whole(MCP.Completion.self, #"{"ref":{"type":"ref/prompt","name":"p"},"argument":{"name":"a","value":"b"},"context":{"arguments":{"c":"d"}},\#(meta)}"#),
        whole(MCP.Completion.Result.self, #"{"completion":{"values":["a"],"total":3,"hasMore":true},\#(done)}"#),
        whole(MCP.Root.List.self, "{\(meta)}"),
        whole(MCP.Root.List.Result.self, #"{"roots":[{"uri":"file:///a","name":"n",\#(meta)}],\#(done)}"#),
        whole(MCP.Root.ListChanged.self, "{\(meta)}"),
        whole(MCP.Subscription.Filter.self, since("2026-07-28"), "Filter", #"{"toolsListChanged":true,"promptsListChanged":false,"resourcesListChanged":true,"resourceSubscriptions":["a:1"]}"#),
        whole(MCP.Subscription.Listen.self, since("2026-07-28"), #"{"notifications":{"promptsListChanged":true},\#(meta)}"#),
        whole(MCP.Subscription.Acknowledged.self, since("2026-07-28"), #"{"notifications":{"promptsListChanged":true},\#(meta)}"#),
    ]

    static let questions: [Whole] = [
        whole(
            MCP.Sampling.CreateMessage.self,
            #"{"messages":[{"role":"user","content":\#(said),\#(meta)}],"modelPreferences":{"hints":[{"name":"m"}],"costPriority":0.1,"speedPriority":0.2,"intelligencePriority":0.3},"systemPrompt":"s","includeContext":"none","temperature":0.7,"maxTokens":10,"stopSequences":["x"],"metadata":{"k":1},"tools":[\#(tool)],"toolChoice":{"mode":"auto"},\#(meta)}"#
        ),
        whole(MCP.Sampling.CreateMessage.self, ["2025-11-25"], #"{"messages":[],"maxTokens":10,"task":{"ttl":60000}}"#),
        whole(MCP.Sampling.CreateMessage.Result.self, #"{"role":"assistant","content":\#(said),"model":"m","stopReason":"endTurn",\#(meta)}"#),
        whole(MCP.Sampling.Choice.self, since("2025-11-25"), "Choice", #"{"mode":"required"}"#),
        whole(MCP.Sampling.Use.self, since("2025-11-25"), "a tool use", #"{"type":"tool_use","id":"1","name":"t","input":{"a":1},\#(meta)}"#),
        whole(
            MCP.Sampling.Outcome.self,
            since("2025-11-25"),
            "a tool result",
            #"{"type":"tool_result","toolUseId":"1","content":[\#(said)],"structuredContent":{"a":1},"isError":true,\#(meta)}"#
        ),
        whole(MCP.Elicitation.Complete.self, #"{"elicitationId":"e",\#(meta)}"#),
        whole(
            MCP.Elicitation.Create.self,
            since("2025-06-18"),
            "elicitation",
            #"{"message":"m","mode":"form","requestedSchema":{"type":"object","properties":{"a":{"type":"string"}},"required":["a"]},\#(meta)}"#
        ),
        whole(MCP.Elicitation.Create.self, ["2025-11-25"], #"{"message":"m","mode":"url","url":"https://a.b","elicitationId":"e","task":{"ttl":1}}"#),
        whole(MCP.Elicitation.Create.self, since("2026-07-28"), #"{"message":"m","mode":"url","url":"https://a.b","elicitationId":"e","task":{"ttl":1}}"#),
        whole(MCP.Elicitation.Create.Result.self, since("2025-06-18"), "elicitation", #"{"action":"accept","content":{"a":"b"},\#(meta)}"#),
        whole(
            MCP.Elicitation.Required.self,
            since("2025-11-25"),
            "Required",
            #"{"elicitations":[{"message":"m","mode":"url","url":"https://a.b","elicitationId":"e"}]}"#
        ),
        whole(MCP.Elicitation.Property.self, #"{"title":"T","description":"D","type":"string","minLength":1,"maxLength":9,"format":"email","default":"x"}"#),
        whole(MCP.Elicitation.Property.self, #"{"type":"number","minimum":0.5,"maximum":2.5,"default":1.5}"#),
        whole(MCP.Elicitation.Property.self, #"{"type":"boolean","default":true}"#),
        whole(MCP.Elicitation.Property.self, #"{"type":"string","enum":["r","g"],"enumNames":["Red","Green"],"default":"g"}"#),
        whole(MCP.Elicitation.Property.self, since("2025-11-25"), "titled options", #"{"type":"string","oneOf":[{"const":"r","title":"Red"}],"default":"r"}"#),
        whole(
            MCP.Elicitation.Property.self,
            since("2025-11-25"),
            "a choice of several",
            #"{"type":"array","items":{"type":"string","enum":["r"]},"minItems":1,"maxItems":2,"default":["r"]}"#
        ),
        whole(MCP.Elicitation.Property.self, since("2025-11-25"), "a choice of several", #"{"type":"array","items":{"anyOf":[{"const":"r","title":"Red"}]}}"#),
        whole(MCP.Input.Request.self, since("2026-07-28"), "an input request", #"{"method":"roots/list","params":{\#(meta)}}"#),
        whole(MCP.Input.Request.self, since("2026-07-28"), #"{"method":"sampling/createMessage","params":{"messages":[],"maxTokens":1}}"#),
        whole(MCP.Input.Response.self, since("2026-07-28"), "an input response", #"{"roots":[{"uri":"file:///a"}]}"#),
        whole(MCP.Input.Response.self, since("2026-07-28"), #"{"action":"decline"}"#),
        whole(
            MCP.Input.Required.self,
            since("2026-07-28"),
            "an input-required result",
            #"{"resultType":"input_required","inputRequests":{"r":{"method":"roots/list"}},\#(meta)}"#
        ),
        whole(MCP.Input.Required.self, since("2026-07-28"), #"{"resultType":"input_required","requestState":"s"}"#),
    ]

    static let tasks: [Whole] = [
        whole(MCP.Task.self, ["2025-11-25"], "a task", "{\(task)}"),
        whole(MCP.Task.self, ["2025-11-25"], #"{"taskId":"1","status":"working","createdAt":"2025-11-25T10:30:00Z","lastUpdatedAt":"2025-11-25T10:31:00Z","ttl":null}"#),
        whole(MCP.Task.Created.self, ["2025-11-25"], "Created", #"{"task":{\#(task)},\#(meta)}"#),
        whole(MCP.Task.Metadata.self, ["2025-11-25"], "Metadata", #"{"ttl":60000}"#),
        whole(MCP.Tool.Call.self, ["2025-11-25"], #"{"name":"t","task":{"ttl":60000}}"#),
        whole(MCP.Task.Get.self, #"{"taskId":"1",\#(meta)}"#),
        whole(MCP.Task.Payload.self, #"{"taskId":"1",\#(meta)}"#),
        whole(MCP.Task.Cancel.self, #"{"taskId":"1",\#(meta)}"#),
        whole(MCP.Task.List.self, #"{"cursor":"c",\#(meta)}"#),
        whole(MCP.Task.List.Result.self, ["2025-11-25"], "Result", #"{"tasks":[{\#(task)}],"nextCursor":"c",\#(meta)}"#),
    ]
}

extension `ModelContextProtocol.Writer Tests` {
    @Test(arguments: parties + offers + questions + tasks)
    func `every member is written back in every revision that has the type, and the type is refused in the others`(whole: Whole) throws {
        let value = Value(try JSON.parse(whole.text))
        let own = try #require(whole.versions.first)
        for version in MCP.Version.all {
            if whole.versions.contains(version) {
                let written = try whole.write(value, version, version)
                #expect(Specification.same(written, value), "\(version): \(JSON(written).serialize())")
            } else if let what = whole.what {
                let refusal = "\(what) is not in revision \(version)"
                #expect(Fixture.refusal { try whole.read(value, version) } == refusal)
                #expect(Fixture.refusal { try whole.write(value, own, version) } == refusal)
            }
        }
    }

    @Test
    func `what is read has its values under their names`() throws {
        let values = Value(try JSON.parse(#"{"values":["a"],"total":3,"hasMore":true}"#))
        #expect(try MCP.Completion.Values(values, in: "2025-11-25").total == 3)
        #expect(try MCP.Annotations(Value(try JSON.parse(#"{"priority":0.5}"#)), in: "2025-11-25").priority == 0.5)
        let result = Value(try JSON.parse(#"{"content":[],"structuredContent":{"a":1}}"#))
        #expect(try MCP.Tool.Call.Result(result, in: "2025-11-25").structuredContent == ["a": 1])
        #expect(try MCP.Tool.Call.Result(result, in: "2026-07-28").structuredContent == ["a": 1])
        let answered = Value(try JSON.parse(#"{"name":"t","inputResponses":{"r":{"action":"decline"}}}"#))
        #expect(try MCP.Tool.Call(answered, in: "2026-07-28").retry?.responses?.count == 1)
        #expect(try MCP.Tool.Call(answered, in: "2025-11-25").retry == nil)
        #expect(try MCP.Tool.Call(["name": "t"], in: "2026-07-28").retry == nil)
        #expect(try MCP.Tool.Call(["name": "t", "requestState": "s"], in: "2026-07-28").retry?.state == "s")
        #expect(try Fixture.refusal(of: #"{"progressToken":true}"#, as: MCP.Meta.self, in: "2025-11-25") == "invalid progress token")
    }

    @Test
    func `a type that says its kind is refused under another`() throws {
        #expect(try Fixture.refusal(of: #"{"type":"text","id":"1","name":"t","input":{}}"#, as: MCP.Sampling.Use.self, in: "2025-11-25") == "type is not tool_use")
        #expect(try Fixture.refusal(of: #"{"type":"text","toolUseId":"1","content":[]}"#, as: MCP.Sampling.Outcome.self, in: "2025-11-25") == "type is not tool_result")
        #expect(try Fixture.refusal(of: #"{"resultType":"complete","requestState":"s"}"#, as: MCP.Input.Required.self, in: "2026-07-28") == "resultType is not input_required")
        #expect(try Fixture.refusal(of: #"{"jsonrpc":"1.0","id":1,"error":{"code":1,"message":"m"}}"#, as: MCP.Failure.self, in: "2025-11-25") == "jsonrpc is not 2.0")
        let numbers = #"{"type":"array","items":{"type":"number","enum":["1"]}}"#
        #expect(try Fixture.refusal(of: numbers, as: MCP.Elicitation.Property.self, in: "2025-11-25") == "type is not string")
    }

    @Test
    func `an icon and the annotations of a tool are not read in a revision before them`() throws {
        #expect(try Fixture.refusal(of: #"{"src":"https://a.b/c"}"#, as: MCP.Icon.self, in: "2025-06-18") == "an icon is not in revision 2025-06-18")
        #expect(try Fixture.refusal(of: "{}", as: MCP.Tool.Annotations.self, in: "2024-11-05") == "a tool annotation is not in revision 2024-11-05")
    }

    @Test
    func `a title is told of a prompt only where the revision has it`() throws {
        let titled = Value(try JSON.parse(#"{"type":"ref/prompt","name":"p","title":"T"}"#))
        let plain = Value(try JSON.parse(#"{"type":"ref/prompt","name":"p"}"#))
        #expect(try MCP.Completion.Reference(titled, in: "2025-03-26") == .prompt(name: "p", title: nil))
        #expect(try MCP.Completion.Reference(titled, in: "2025-06-18") == .prompt(name: "p", title: "T"))
        #expect(try MCP.Completion.Reference.prompt(name: "p", title: "T").value(in: "2025-03-26") == plain)
        #expect(try MCP.Completion.Reference.prompt(name: "p", title: "T").value(in: "2025-06-18") == titled)
    }

    @Test
    func `a link is asked for from 2025-11-25`() {
        let link = MCP.Elicitation.Create(message: "m", mode: .url("https://a.b", elicitationID: "e"))
        #expect(Fixture.refusal { try link.value(in: "2025-06-18") } == "elicitation at a URL is not in revision 2025-06-18")
    }

    @Test
    func `the parts of a form are written in the order of their names`() throws {
        let names = ["h", "c", "a", "f", "b", "g", "e", "d"]
        let properties = Dictionary(uniqueKeysWithValues: names.map { ($0, MCP.Elicitation.Property(kind: .boolean())) })
        let written = try MCP.Elicitation.Schema(properties: properties).value(in: "2025-11-25")
        #expect(written["properties"]?.object?.map(\.key) == ["a", "b", "c", "d", "e", "f", "g", "h"])
    }

    @Test
    func `a method that the revision does not have is not asked, answered or read`() throws {
        let missing = "Method not found"
        let id = JSONRPC.ID.string("1")
        #expect(Fixture.refusal { try MCP.Discover().request(id: id, in: "2025-11-25") } == missing)
        #expect(Fixture.refusal { try MCP.Ping.response(MCP.Empty(), id: id, in: "2026-07-28") } == missing)
        #expect(Fixture.refusal { try MCP.Ping.answer(of: JSONRPC.Response(id: id, result: .success([:])), in: "2026-07-28") } == missing)
    }
}
