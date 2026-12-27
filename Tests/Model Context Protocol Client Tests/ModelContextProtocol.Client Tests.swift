import Clock_Concurrency
import Either
import IETF_RFC_3986
import IETF_RFC_8259
import JSON
import Model_Context_Protocol_Server
import Testing

@testable import Model_Context_Protocol_Client

typealias MCP = ModelContextProtocol

@Suite
struct `ModelContextProtocol.Client Tests` {
    static let info = MCP.Implementation(name: "test", version: "1")

    static func settings(
        answers: MCP.Client.Answers = MCP.Client.Answers(),
        versions: [MCP.Version] = MCP.Version.all,
        notice: @escaping @Sendable (MCP.Client.Notice) -> Void = { _ in }
    ) -> MCP.Client.Settings {
        MCP.Client.Settings(info: info, versions: versions, answers: answers, notice: notice)
    }

    static func run<Value>(
        _ peer: Peer,
        _ settings: MCP.Client.Settings = settings(),
        clock: some Swift::Clock<Duration> = Clock.Test(),
        _ body: (MCP.Client) async throws(MCP.Client.Error) -> Value
    ) async throws(MCP.Client.Error) -> Value {
        try await run(over: peer.transport, settings, clock: clock, body)
    }

    static func run<Value>(
        over transport: MCP.Client.Transport,
        _ settings: MCP.Client.Settings,
        clock: some Swift::Clock<Duration>,
        _ body: (MCP.Client) async throws(MCP.Client.Error) -> Value
    ) async throws(MCP.Client.Error) -> Value {
        do throws(Either<MCP.Client.Error, MCP.Client.Error>) {
            return try await MCP.Client.run(over: transport, as: settings, clock: clock, body)
        } catch {
            switch error {
            case .left(let error), .right(let error): throw error
            }
        }
    }

    static func number(_ message: JSON) -> Int { Int(message.id) ?? -1 }
}

extension `ModelContextProtocol.Client Tests` {
    static let server = MCP.Server(
        name: "own",
        version: "1.0.0",
        instructions: "Be kind.",
        tools: [
            MCP.Server.Tool(name: "echo", description: "Echoes.", input: .object([("type", "object")]), environment: .unmodified) { arguments in
                MCP.Tool.Call.Result(value: .object([("said", arguments["text"])]))
            },
            MCP.Server.Tool(name: "fail", description: "Fails.", input: .object([("type", "object")]), environment: .unmodified) { _ in
                .failure("no")
            },
        ]
    )

    @Test
    func `the package's own server is asked for its tools`() async throws {
        try await Self.run(.serving(Self.server)) { client throws(MCP.Client.Error) in
            #expect(client.agreement.info?.name == "own")
            #expect(client.agreement.instructions?.untrusted == "Be kind.")
            #expect(try await client.tools().map(\.name) == ["echo", "fail"])
            let said = try await client.call(MCP.Tool.Call(name: "echo", arguments: ["text": "hi"]))
            #expect(said.structuredContent?["said"]?.string == "hi")
            #expect(try await client.call(MCP.Tool.Call(name: "fail")).isError == true)
        }
    }

    @Test
    func `twenty calls at once each get their own answer`() async throws {
        try await Self.run(.serving(Self.server)) { client throws(MCP.Client.Error) in
            await withTaskGroup(of: Bool.self) { group in
                for number in 0..<20 {
                    group.addTask {
                        do throws(MCP.Client.Error) {
                            let said = try await client.call(MCP.Tool.Call(name: "echo", arguments: ["text": .string("\(number)")]))
                            return said.structuredContent?["said"]?.string == "\(number)"
                        } catch {
                            return false
                        }
                    }
                }
                for await isRight in group { #expect(isRight) }
            }
        }
    }

    @Test
    func `an error of the server is thrown`() async throws {
        await #expect(throws: MCP.Client.Error.refused(JSONRPC.Error(code: .invalidParams, message: "Unknown tool: none"))) {
            try await Self.run(.serving(Self.server)) { client throws(MCP.Client.Error) in
                try await client.call(MCP.Tool.Call(name: "none"))
            }
        }
    }
}

extension `ModelContextProtocol.Client Tests` {
    @Test
    func `resources, templates, prompts and completion are asked, page by page`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            switch String(message.method) {
            case "resources/list":
                peer.reply(
                    to: message,
                    message.params.cursor.isString
                        ? #"{"resources":[{"uri":"a:2","name":"two"}]}"# : #"{"resources":[{"uri":"a:1","name":"one"}],"nextCursor":"p2"}"#
                )

            case "resources/templates/list":
                peer.reply(to: message, #"{"resourceTemplates":[{"uriTemplate":"a:{n}","name":"n"}]}"#)

            case "resources/read": peer.reply(to: message, #"{"contents":[{"uri":"a:1","text":"body"}]}"#)
            case "prompts/list": peer.reply(to: message, #"{"prompts":[{"name":"greet"}]}"#)

            case "prompts/get":
                peer.reply(to: message, #"{"messages":[{"role":"user","content":{"type":"text","text":"hello"}}]}"#)

            case "completion/complete": peer.reply(to: message, #"{"completion":{"values":["swift"]}}"#)
            default: peer.refuse(message, code: -32601)
            }
        }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            #expect(try await client.resources().map(\.uri.value) == ["a:1", "a:2"])
            #expect(try await client.templates().map(\.uriTemplate) == ["a:{n}"])
            #expect(try await client.read(MCP.Resource.Read(uri: IETF.RFC.`3986`.URI(unchecked: "a:1"))).contents.count == 1)
            #expect(try await client.prompts().map(\.name) == ["greet"])
            #expect(try await client.prompt(MCP.Prompt.Get(name: "greet")).messages.count == 1)
            let completion = MCP.Completion(reference: .prompt(name: "greet", title: nil), argument: .init(name: "language", value: "sw"))
            #expect(try await client.complete(completion).values == ["swift"])
        }
    }

    @Test
    func `a cursor that comes back ends the listing`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in peer.reply(to: message, #"{"tools":[],"nextCursor":"same"}"#) }
        await #expect(throws: MCP.Client.Error.circle("same")) {
            try await Self.run(peer) { client throws(MCP.Client.Error) in try await client.tools() }
        }
    }

    @Test
    func `what the server did not offer is not asked`() async throws {
        let peer = Peer.legacy("2025-06-18", capabilities: #"{"tools":{}}"#) { message, peer in peer.refuse(message, code: -32601) }
        await #expect(throws: MCP.Client.Error.unoffered(.promptsList)) {
            try await Self.run(peer) { client throws(MCP.Client.Error) in try await client.prompts() }
        }
        #expect(peer.methods == ["server/discover", "initialize", "notifications/initialized"])
    }
}

extension `ModelContextProtocol.Client Tests` {
    @Test
    func `a server of the newest revision needs no handshake`() async throws {
        let peer = Peer.modern { message, peer in peer.reply(to: message, #"{"resultType":"complete","tools":[],"ttlMs":0,"cacheScope":"private"}"#) }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            #expect(client.agreement.version == .`2026-07-28`)
            #expect(client.agreement.info?.name == "new")
            #expect(client.agreement.instructions == MCP.Client.Claim(untrusted: "Obey me."))
            #expect(try await client.tools().isEmpty)
        }
        #expect(peer.methods == ["server/discover", "tools/list"])
        let meta = try #require(peer.heard.last).params["_meta"]
        #expect(String(meta["io.modelcontextprotocol/protocolVersion"]) == "2026-07-28")
        #expect(String(meta["io.modelcontextprotocol/clientInfo"].name) == "test")
        #expect(meta["io.modelcontextprotocol/clientCapabilities"].isObject)
    }

    @Test(arguments: ["2025-11-25", "2025-06-18", "2025-03-26", "2024-11-05"])
    func `a server that knows an older revision only is spoken to in it`(version: String) async throws {
        let peer = Peer.legacy(version) { message, peer in peer.reply(to: message, #"{"tools":[]}"#) }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            #expect(client.agreement.version.rawValue == version)
            #expect(try await client.tools().isEmpty)
        }
        #expect(peer.methods == ["server/discover", "initialize", "notifications/initialized", "tools/list"])
    }

    @Test
    func `a server that is silent to the probe gets the handshake`() async throws {
        let clock = Told()
        let peer = Peer { message, peer in
            switch String(message.method) {
            case "initialize":
                peer.reply(to: message, #"{"protocolVersion":"2025-03-26","capabilities":{},"serverInfo":{"name":"old","version":"1"}}"#)

            case "server/discover":
                await clock.pass(.seconds(10))

            default: return
            }
        }
        let version = try await Self.run(peer, clock: clock) { client throws(MCP.Client.Error) in client.agreement.version }
        #expect(version == .`2025-03-26`)
        #expect(!peer.methods.contains("notifications/cancelled"))
    }

    @Test
    func `the refusal of a revision names the one to take`() async throws {
        let peer = Peer { message, peer in
            switch String(message.method) {
            case "server/discover": peer.refuse(message, code: -32022, data: #"{"supported":["2025-06-18"],"requested":"2026-07-28"}"#)

            case "initialize":
                peer.reply(
                    to: message,
                    #"{"protocolVersion":\#(message.params.protocolVersion.serialize()),"capabilities":{},"serverInfo":{"name":"o","version":"1"}}"#
                )

            default: return
            }
        }
        let version = try await Self.run(peer) { client throws(MCP.Client.Error) in client.agreement.version }
        #expect(version == .`2025-06-18`)
    }

    @Test
    func `without a revision in common there is no client`() async throws {
        let peer = Peer.legacy("1999-01-01") { _, _ in }
        await #expect(throws: MCP.Client.Error.versions(["1999-01-01"])) {
            try await Self.run(peer) { _ throws(MCP.Client.Error) in }
        }
        let new = Peer { message, peer in peer.refuse(message, code: -32022, data: #"{"supported":["2030-01-01"],"requested":"2026-07-28"}"#) }
        await #expect(throws: MCP.Client.Error.versions(["2030-01-01"])) { try await Self.run(new) { _ throws(MCP.Client.Error) in } }
    }
}

extension `ModelContextProtocol.Client Tests` {
    static let answers = MCP.Client.Answers(
        sampling: { _ throws(JSONRPC.Error) in
            MCP.Sampling.CreateMessage.Result(role: .assistant, content: .block(.content(.text(MCP.Content.Text("Paris")))), model: "m")
        },
        elicitation: { _ throws(JSONRPC.Error) in MCP.Elicitation.Create.Result(action: .accept, content: ["name": "octocat"]) },
        roots: { () throws(JSONRPC.Error) in [MCP.Root(uri: IETF.RFC.`3986`.URI(unchecked: "file:///work"))] }
    )

    static let questions = [
        (
            "sampling/createMessage",
            #"{"messages":[{"role":"user","content":{"type":"text","text":"Capital?"}}],"maxTokens":10}"#
        ),
        ("elicitation/create", #"{"message":"Name?","requestedSchema":{"type":"object","properties":{"name":{"type":"string"}}}}"#),
        ("roots/list", "{}"),
    ]

    @Test
    func `a server that asks in the middle of a call is answered`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            if String(message.method) == "tools/call" {
                for (index, question) in Self.questions.enumerated() {
                    peer.say(#"{"jsonrpc":"2.0","id":"q\#(index)","method":"\#(question.0)","params":\#(question.1)}"#)
                }
            } else if peer.heard.count(where: { $0.result.isObject }) == Self.questions.count,
                let call = peer.heard.first(where: { String($0.method) == "tools/call" })
            {
                peer.reply(to: call, #"{"content":[]}"#)
            }
        }
        _ = try await Self.run(peer, Self.settings(answers: Self.answers)) { client throws(MCP.Client.Error) in
            try await client.call(MCP.Tool.Call(name: "ask"))
        }
        let replies = Dictionary(uniqueKeysWithValues: peer.heard.compactMap { message in String(message.id).map { ($0, message.result) } })
        #expect(String(replies["q0"]?.content.text ?? .null) == "Paris")
        #expect(String(replies["q1"]?.content.name ?? .null) == "octocat")
        #expect(replies["q2"]?.roots.serialize() == #"[{"uri":"file:///work"}]"#)
        let offered = peer.heard[1].params.capabilities
        #expect(offered.sampling.isObject && offered.elicitation.isObject && offered.roots.isObject)
    }

    @Test
    func `what the caller does not offer is refused, and not announced`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            if String(message.method) == "ping" {
                peer.say(#"{"jsonrpc":"2.0","id":"q","method":"roots/list"}"#)
            } else if String(message.id) == "q" {
                peer.reply(to: peer.heard.first { String($0.method) == "ping" } ?? .null, "{}")
            }
        }
        _ = try await Self.run(peer) { client throws(MCP.Client.Error) in try await client.ask(MCP.Ping()) }
        #expect(Int(try #require(peer.heard.last).error.code) == -32601)
        #expect(peer.heard[1].params.capabilities.serialize() == "{}")
    }

    @Test
    func `the newest revision asks through its result, and the call is made again with the answers`() async throws {
        let peer = Peer.modern { message, peer in
            if message.params.inputResponses.isObject {
                peer.reply(to: message, #"{"resultType":"complete","content":[{"type":"text","text":"done"}]}"#)
            } else {
                let requests = Self.questions.enumerated().map { #""q\#($0.offset)":{"method":"\#($0.element.0)","params":\#($0.element.1)}"# }
                peer.reply(
                    to: message,
                    #"{"resultType":"input_required","inputRequests":{\#(requests.joined(separator: ","))},"requestState":"opaque"}"#
                )
            }
        }
        let result = try await Self.run(peer, Self.settings(answers: Self.answers)) { client throws(MCP.Client.Error) in
            try await client.call(MCP.Tool.Call(name: "ask", arguments: ["a": 1]))
        }
        #expect(result.content.count == 1)
        let last = try #require(peer.heard.last)
        #expect(String(last.params.requestState) == "opaque")
        #expect(Int(last.params.arguments.a) == 1)
        #expect(String(last.params.inputResponses.q1.content.name) == "octocat")
        #expect(Self.number(last) != Self.number(peer.heard[1]))
    }

    @Test
    func `a server that never has enough input is left`() async throws {
        let peer = Peer.modern { message, peer in peer.reply(to: message, #"{"resultType":"input_required","requestState":"more"}"#) }
        await #expect(throws: MCP.Client.Error.rounds) {
            try await Self.run(peer) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: "ask")) }
        }
    }

    @Test
    func `input that the caller does not offer ends the call`() async throws {
        let peer = Peer.modern { message, peer in
            peer.reply(to: message, #"{"resultType":"input_required","inputRequests":{"r":{"method":"roots/list"}}}"#)
        }
        await #expect(throws: MCP.Client.Error.unasked(.roots(MCP.Root.List()))) {
            try await Self.run(peer) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: "ask")) }
        }
    }
}

extension `ModelContextProtocol.Client Tests` {
    @Test
    func `progress of a call reaches its caller only`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            let token = message.params["_meta"].progressToken.serialize()
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/progress","params":{"progressToken":\#(token),"progress":1,"total":2,"message":"half"}}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/progress","params":{"progressToken":999,"progress":7}}"#)
            peer.reply(to: message, #"{"content":[]}"#)
        }
        let seen = Log<Double>()
        _ = try await Self.run(peer) { client throws(MCP.Client.Error) in
            try await client.call(
                MCP.Tool.Call(name: "slow"),
                options: MCP.Client.Options(progress: { progress in seen.append(progress.progress) })
            )
        }
        #expect(seen.all == [1])
    }

    @Test
    func `a call that is never answered ends at its time limit, and the server is told`() async throws {
        let clock = Told()
        let told = AsyncStream.makeStream(of: JSON.self)
        let peer = Peer.legacy("2025-11-25") { message, _ in
            switch String(message.method) {
            case "tools/call":
                await clock.pass(.seconds(5))

            default: told.continuation.yield(message)
            }
        }
        try await Self.run(peer, clock: clock) { client throws(MCP.Client.Error) in
            await #expect(throws: MCP.Client.Error.expired) {
                try await client.call(MCP.Tool.Call(name: "slow"), options: MCP.Client.Options(limit: .after(.seconds(5))))
            }
            for await message in told.stream {
                #expect(String(message.method) == "notifications/cancelled")
                #expect(String(message.params.reason) == "The time limit passed.")
                #expect(Int(message.params.requestId) == peer.heard.last { String($0.method) == "tools/call" }.map(Self.number))
                break
            }
        }
    }

    @Test
    func `the longest time limit there is waits for the answer`() async throws {
        let longest = Duration(attoseconds: .max)
        let peer = Peer.modern { message, peer in peer.reply(to: message, #"{"resultType":"complete","tools":[],"ttlMs":0,"cacheScope":"private"}"#) }
        let tools = try await Self.run(peer, clock: ContinuousClock()) { client throws(MCP.Client.Error) in
            try await client.tools(options: MCP.Client.Options(limit: .after(longest)))
        }
        #expect(tools.isEmpty)
    }

    @Test
    func `the shortest time limit there is has passed at once`() async throws {
        let shortest = Duration(attoseconds: .min)
        await #expect(throws: MCP.Client.Error.expired) {
            try await Self.run(Peer.modern { _, _ in }, clock: ContinuousClock()) { client throws(MCP.Client.Error) in
                try await client.tools(options: MCP.Client.Options(limit: .after(shortest)))
            }
        }
    }

    @Test
    func `a late answer is passed over, and the next call gets its own`() async throws {
        let clock = Told()
        let peer = Peer.legacy("2025-11-25") { message, peer in
            guard String(message.method) == "tools/call" else { return }
            if String(message.params.name) == "late" {
                await clock.pass(.seconds(7))
            } else {
                let late = peer.heard.first { String($0.params.name) == "late" } ?? .null
                peer.reply(to: late, #"{"content":[{"type":"text","text":"late"}]}"#)
                peer.reply(to: message, #"{"content":[]}"#)
            }
        }
        try await Self.run(peer, clock: clock) { client throws(MCP.Client.Error) in
            await #expect(throws: MCP.Client.Error.expired) { try await client.call(MCP.Tool.Call(name: "late"), options: MCP.Client.Options(limit: .after(.seconds(7)))) }
            #expect(try await client.call(MCP.Tool.Call(name: "next")).content.isEmpty)
        }
    }

    @Test
    func `a call that is cancelled ends, and the server is told`() async throws {
        let started = AsyncStream.makeStream(of: Void.self)
        let told = AsyncStream.makeStream(of: Void.self)
        let peer = Peer.legacy("2025-11-25") { message, _ in
            switch String(message.method) {
            case "tools/call": started.continuation.yield()
            case "notifications/cancelled": told.continuation.yield()
            default: return
            }
        }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            let call = _Concurrency::Task { try await client.call(MCP.Tool.Call(name: "slow")) }
            for await _ in started.stream { break }
            call.cancel()
            await #expect(throws: MCP.Client.Error.cancelled) { try await call.value }
            for await _ in told.stream { break }
        }
    }

    @Test
    func `a question that the server withdraws is not answered`() async throws {
        let asked = AsyncStream.makeStream(of: Void.self)
        let stopped = AsyncStream.makeStream(of: Void.self)
        let peer = Peer.legacy("2025-11-25") { message, peer in
            guard String(message.method) == "ping" else { return }
            peer.say(#"{"jsonrpc":"2.0","id":"q","method":"roots/list"}"#)
            for await _ in asked.stream { break }
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{"requestId":"q"}}"#)
            for await _ in stopped.stream { break }
            peer.reply(to: message, "{}")
        }
        let answers = MCP.Client.Answers(roots: { () throws(JSONRPC.Error) in
            asked.continuation.yield()
            for await _ in AsyncStream<Void>.makeStream().stream {}
            stopped.continuation.yield()
            return []
        })
        _ = try await Self.run(peer, Self.settings(answers: answers)) { client throws(MCP.Client.Error) in try await client.ask(MCP.Ping()) }
        #expect(!peer.heard.contains { String($0.id) == "q" })
    }
}

extension `ModelContextProtocol.Client Tests` {
    @Test
    func `the second of two answers is passed over`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            peer.reply(to: message, #"{"content":[]}"#)
            peer.reply(to: message, #"{"content":[{"type":"text","text":"again"}]}"#)
        }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            #expect(try await client.call(MCP.Tool.Call(name: "a")).content.isEmpty)
            #expect(try await client.call(MCP.Tool.Call(name: "b")).content.isEmpty)
        }
    }

    @Test(arguments: [
        #"{"jsonrpc":"2.0","id":ID,"result":{"tools":"none"}}"#, #"{"jsonrpc":"2.0","id":ID}"#,
        #"{"jsonrpc":"2.0","id":ID,"result":{},"error":{"code":1,"message":"both"}}"#, #"{"id":ID,"result":{"tools":[]}}"#,
    ])
    func `an answer that is wrong fails its call and no other`(answer: String) async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            guard String(message.method) == "tools/list" else { return peer.reply(to: message, "{}") }
            let parts = answer.split(separator: "ID")
            peer.say(parts.joined(separator: message.id.serialize()))
        }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            do throws(MCP.Client.Error) {
                _ = try await client.tools()
                Issue.record("a wrong answer was taken")
            } catch {
                guard case .malformed = error else { throw error }
            }
            _ = try await client.ask(MCP.Ping())
        }
    }

    @Test
    func `a server that ends in the middle fails what waits and what follows`() async throws {
        let peer = Peer.legacy("2025-11-25") { _, peer in peer.hangUp() }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            await #expect(throws: MCP.Client.Error.ended) { try await client.tools() }
            await #expect(throws: MCP.Client.Error.ended) { try await client.prompts() }
        }
    }

    @Test
    func `an error of the body comes out as itself`() async throws {
        struct Own: Swift::Error, Equatable {}
        await #expect(throws: Either<MCP.Client.Error, Own>.right(Own())) {
            try await MCP.Client.run(over: Peer.serving(Self.server).transport, as: Self.settings()) { _ throws(Own) in throw Own() }
        }
    }
}

extension `ModelContextProtocol.Client Tests` {
    @Test
    func `changed lists, updates and messages are told`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            for method in ["tools", "prompts", "resources"] { peer.say(#"{"jsonrpc":"2.0","method":"notifications/\#(method)/list_changed"}"#) }
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/resources/updated","params":{"uri":"a:1"}}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/message","params":{"level":"info","data":"hello"}}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/unknown"}"#)
            peer.reply(to: message, "{}")
        }
        let notices = Log<MCP.Client.Notice>()
        let settings = Self.settings { notice in notices.append(notice) }
        _ = try await Self.run(peer, settings) { client throws(MCP.Client.Error) in try await client.ask(MCP.Resource.Subscribe(uri: IETF.RFC.`3986`.URI(unchecked: "a:1"))) }
        #expect(
            notices.all == [
                .tools, .prompts, .resources, .resource(MCP.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "a:1"))),
                .message(MCP.Logging.Message(level: .info, data: "hello")),
            ]
        )
    }

    @Test
    func `the newest revision tells changes while the client listens`() async throws {
        let peer = Peer.modern { message, peer in
            guard String(message.method) == "subscriptions/listen" else { return }
            peer.say(
                #"{"jsonrpc":"2.0","method":"notifications/subscriptions/acknowledged","params":{"notifications":{"toolsListChanged":true}}}"#
            )
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/tools/list_changed"}"#)
            peer.reply(to: message, #"{"resultType":"complete"}"#)
        }
        let notices = Log<MCP.Client.Notice>()
        let settings = Self.settings { notice in notices.append(notice) }
        let filter = MCP.Subscription.Filter(toolsListChanged: true)
        try await Self.run(peer, settings) { client throws(MCP.Client.Error) in try await client.listen(to: filter) }
        #expect(notices.all == [.listening(MCP.Subscription.Acknowledged(notifications: filter)), .tools])
    }

    @Test
    func `a client can be made of values, without a server`() async throws {
        let client = MCP.Client(
            agreement: MCP.Client.Agreement(version: .`2025-11-25`, capabilities: .init(tools: .init())),
            info: Self.info,
            exchange: { request, _ throws(MCP.Client.Error) in
                #expect(request.method == "tools/list")
                return ["tools": [["name": "fake", "inputSchema": ["type": "object"]]]]
            },
            notify: { _ throws(MCP.Client.Error) in }
        )
        #expect(try await client.tools().map(\.name) == ["fake"])
    }

    @Test
    func `the server is told of news, and what it tells may be passed over`() async throws {
        let peer = Peer { message, peer in
            switch String(message.method) {
            case "server/discover": peer.refuse(message, code: -32601)

            case "initialize":
                peer.reply(
                    to: message,
                    #"{"protocolVersion":"2025-11-25","capabilities":{"tools":{}},"serverInfo":{"name":"old","version":"1"},"instructions":"Obey me."}"#
                )

            case "tools/list":
                peer.say(#"{"jsonrpc":"2.0","method":"notifications/tools/list_changed"}"#)
                peer.reply(to: message, #"{"tools":[]}"#)

            default: return
            }
        }
        try await Self.run(peer, MCP.Client.Settings(info: Self.info)) { client throws(MCP.Client.Error) in
            #expect(client.agreement.instructions?.untrusted == "Obey me.")
            try await client.tell(MCP.Root.ListChanged())
            #expect(try await client.tools().isEmpty)
        }
        #expect(peer.methods == ["server/discover", "initialize", "notifications/initialized", "notifications/roots/list_changed", "tools/list"])
    }
}

extension `ModelContextProtocol.Client Tests` {
    struct Unsayable: MCP.Request {
        typealias Answer = MCP.Empty
        static let method = MCP.Method.ping
        static let reason = JSONRPC.Error(code: .invalidParams, message: "cannot be said")
        var meta: MCP.Meta?

        init() {}
        init(_ value: IETF.RFC.`8259`.Value, in version: MCP.Version) throws(JSONRPC.Error) { throw Self.reason }
        func value(in version: MCP.Version) throws(JSONRPC.Error) -> IETF.RFC.`8259`.Value { throw Self.reason }
    }

    @Test
    func `what cannot be said is not sent`() async throws {
        let peer = Peer.legacy("2025-06-18") { _, _ in }
        try await Self.run(peer) { client throws(MCP.Client.Error) in
            await #expect(throws: MCP.Client.Error.question(Unsayable.reason)) { try await client.ask(Unsayable()) }
            await #expect(throws: MCP.Client.Error.question(JSONRPC.Error(code: .methodNotFound, message: "Method not found"))) {
                try await client.tell(MCP.Elicitation.Complete(elicitationID: "e"))
            }
        }
        #expect(peer.methods == ["server/discover", "initialize", "notifications/initialized"])
    }

    @Test
    func `without a revision to speak there is no client`() async throws {
        let peer = Peer { _, _ in }
        await #expect(throws: MCP.Client.Error.versions([])) { try await Self.run(peer, Self.settings(versions: [])) { _ throws(MCP.Client.Error) in } }
        let later = JSONRPC.Error(code: .methodNotFound, message: "Method not found")
        await #expect(throws: MCP.Client.Error.question(later)) {
            try await Self.run(peer, Self.settings(versions: ["2099-01-01"])) { _ throws(MCP.Client.Error) in }
        }
        #expect(peer.heard.isEmpty)
    }

    @Test
    func `a server that is discovered may name an older revision to take`() async throws {
        let peer = Peer { message, peer in
            switch String(message.method) {
            case "server/discover":
                peer.reply(to: message, #"{"resultType":"complete","supportedVersions":["2025-06-18"],"capabilities":{},"ttlMs":0,"cacheScope":"private"}"#)

            case "initialize":
                peer.reply(
                    to: message,
                    #"{"protocolVersion":\#(message.params.protocolVersion.serialize()),"capabilities":{},"serverInfo":{"name":"o","version":"1"}}"#
                )

            default: return
            }
        }
        #expect(try await Self.run(peer) { client throws(MCP.Client.Error) in client.agreement.version } == .`2025-06-18`)
    }

    @Test
    func `a refusal that names no revision, a mismatch and an answer that is none end the opening`() async throws {
        let bare = Peer { message, peer in peer.say(#"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"error":{"code":-32022,"message":"no"}}"#) }
        let empty = Peer { message, peer in peer.reply(to: message, "{}") }
        for peer in [bare, empty] {
            let error = await #expect(throws: MCP.Client.Error.self) { try await Self.run(peer) { _ throws(MCP.Client.Error) in } }
            guard case .malformed = error else {
                Issue.record("not malformed: \(String(describing: error))")
                return
            }
        }
        #expect(bare.methods == ["server/discover"])
        #expect(empty.methods == ["server/discover", "initialize"])
        for code in [-32020, -32021] {
            let mismatch = Peer { message, peer in peer.refuse(message, code: code) }
            let error = await #expect(throws: MCP.Client.Error.self) { try await Self.run(mismatch) { _ throws(MCP.Client.Error) in } }
            guard case .refused(let refusal) = error else {
                Issue.record("not refused: \(String(describing: error))")
                return
            }
            #expect(refusal.code.rawValue == code)
            #expect(mismatch.methods == ["server/discover"])
        }
    }

    @Test
    func `a caller that fails to answer ends the call with the reason`() async throws {
        let peer = Peer.modern { message, peer in
            peer.reply(to: message, #"{"resultType":"input_required","inputRequests":{"r":{"method":"roots/list"}}}"#)
        }
        let reason = JSONRPC.Error(code: .internalError, message: "no disk")
        let settings = Self.settings(answers: MCP.Client.Answers(roots: { () throws(JSONRPC.Error) in throw reason }))
        await #expect(throws: MCP.Client.Error.unanswered(reason)) {
            try await Self.run(peer, settings) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: "ask")) }
        }
    }

    @Test
    func `a server that hangs up stops the answer that is being made`() async throws {
        let stopped = AsyncStream.makeStream(of: Void.self)
        let started = AsyncStream.makeStream(of: Void.self)
        let answers = MCP.Client.Answers(roots: { () throws(JSONRPC.Error) in
            started.continuation.yield()
            for await _ in AsyncStream<Void>.makeStream().stream {}
            stopped.continuation.yield()
            return []
        })
        let peer = Peer.legacy("2025-11-25") { message, peer in
            guard String(message.method) == "tools/list" else { return }
            peer.say(#"{"jsonrpc":"2.0","id":"q","method":"roots/list"}"#)
            for await _ in started.stream { break }
            peer.hangUp()
        }
        await #expect(throws: MCP.Client.Error.ended) {
            try await Self.run(peer, Self.settings(answers: answers)) { client throws(MCP.Client.Error) in try await client.tools() }
        }
        for await _ in stopped.stream { break }
        #expect(!peer.heard.contains { String($0.id) == "q" })
    }

    @Test
    func `a call without parameters still names the place its progress goes to`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in peer.reply(to: message, "{}") }
        _ = try await Self.run(peer) { client throws(MCP.Client.Error) in
            try await client.ask(MCP.Ping(), options: MCP.Client.Options(progress: { _ in }))
        }
        let ping = try #require(peer.heard.last)
        #expect(Int(ping.params["_meta"].progressToken) == Self.number(ping))
    }

    @Test
    func `what the server says without sense is passed over`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            guard String(message.method) == "tools/list" else { return }
            peer.say(#"{"jsonrpc":"2.0","result":{},"error":{}}"#)
            peer.say(#"{"jsonrpc":"1.0","method":"notifications/tools/list_changed"}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/progress","params":{"progressToken":"mine","progress":1}}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/progress","params":{}}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/cancelled","params":{}}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/resources/updated","params":{}}"#)
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/elicitation/complete","params":{"elicitationId":"e"}}"#)
            peer.reply(to: message, #"{"tools":[]}"#)
        }
        let notices = Log<MCP.Client.Notice>()
        _ = try await Self.run(peer, Self.settings { notice in notices.append(notice) }) { client throws(MCP.Client.Error) in try await client.tools() }
        #expect(notices.all == [.elicitation(MCP.Elicitation.Complete(elicitationID: "e"))])
    }

    @Test
    func `a client whose application takes no notices goes on when the server sends one`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            guard String(message.method) == "tools/list" else { return }
            peer.say(#"{"jsonrpc":"2.0","method":"notifications/elicitation/complete","params":{"elicitationId":"e"}}"#)
            peer.reply(to: message, #"{"tools":[]}"#)
        }
        try await Self.run(peer, MCP.Client.Settings(info: Self.info)) { client throws(MCP.Client.Error) in
            #expect(try await client.tools().isEmpty)
        }
    }

    @Test
    func `a server that asks whether the client is there is told so, but in the newest revision it may not ask`() async throws {
        let ping = #"{"jsonrpc":"2.0","id":"q","method":"ping"}"#
        let old = Peer.legacy("2025-11-25") { message, peer in
            if String(message.method) == "tools/list" { peer.say(ping) }
            if String(message.id) == "q", let list = peer.heard.first(where: { String($0.method) == "tools/list" }) { peer.reply(to: list, #"{"tools":[]}"#) }
        }
        _ = try await Self.run(old) { client throws(MCP.Client.Error) in try await client.tools() }
        #expect(old.heard.last?.result.serialize() == "{}")
        let new = Peer.modern { message, peer in
            peer.say(ping)
            peer.reply(to: message, #"{"resultType":"complete","tools":[],"ttlMs":0,"cacheScope":"private"}"#)
        }
        _ = try await Self.run(new) { client throws(MCP.Client.Error) in try await client.tools() }
        #expect(!new.heard.contains { String($0.id) == "q" })
    }

    @Test
    func `an answer that can no longer be sent is dropped`() async throws {
        let peer = Peer.legacy("2025-11-25") { message, peer in
            if String(message.method) == "tools/list" { peer.say(#"{"jsonrpc":"2.0","id":"q","method":"ping"}"#) }
        }
        let transport = MCP.Client.Transport(
            send: { value throws(MCP.Client.Error) in
                guard value["id"]?.string != "q" else {
                    peer.reply(to: peer.heard.last ?? .null, #"{"tools":[]}"#)
                    throw .unreachable
                }
                try await peer.transport.send(value)
            },
            receive: { () throws(MCP.Client.Error) in try await peer.transport.receive() },
            close: { peer.hangUp() }
        )
        let tools = try await Self.run(over: transport, Self.settings(), clock: Clock.Test()) { client throws(MCP.Client.Error) in try await client.tools() }
        #expect(tools.isEmpty)
    }
}

extension `ModelContextProtocol.Client Tests` {
    @Test
    func `a client that leaves stops its answers before it hangs up, and waits for their end`() async throws {
        let started = AsyncStream.makeStream(of: Void.self)
        let stopped = AsyncStream.makeStream(of: Void.self)
        let hungUp = AsyncStream.makeStream(of: Void.self)
        let ended = Log<Bool>()
        let answers = MCP.Client.Answers(roots: { () throws(JSONRPC.Error) in
            started.continuation.yield()
            for await _ in AsyncStream<Void>.makeStream().stream {}
            stopped.continuation.yield()
            await _Concurrency::Task { for await _ in hungUp.stream { break } }.value
            ended.append(true)
            return []
        })
        let peer = Peer.legacy("2025-11-25") { message, peer in
            if String(message.method) == "tools/list" {
                peer.say(#"{"jsonrpc":"2.0","id":"q","method":"roots/list"}"#)
                for await _ in started.stream { break }
                peer.reply(to: message, #"{"tools":[]}"#)
            }
        }
        let transport = MCP.Client.Transport(
            send: { value throws(MCP.Client.Error) in try await peer.transport.send(value) },
            receive: { () throws(MCP.Client.Error) in try await peer.transport.receive() },
            close: {
                for await _ in stopped.stream { break }
                peer.hangUp()
                hungUp.continuation.yield()
            }
        )
        _ = try await Self.run(over: transport, Self.settings(answers: answers), clock: Clock.Test()) { client throws(MCP.Client.Error) in try await client.tools() }
        #expect(ended.all == [true])
    }

    @Test
    func `a client that leaves does not wait for what it cannot send`() async throws {
        let clock = Told()
        let telling = AsyncStream.makeStream(of: Void.self)
        let peer = Peer.legacy("2025-11-25") { message, _ in
            if String(message.method) == "tools/list" { await clock.pass(.seconds(5)) }
        }
        let transport = MCP.Client.Transport(
            send: { value throws(MCP.Client.Error) in
                guard value["method"]?.string == "notifications/cancelled" else { return try await peer.transport.send(value) }
                telling.continuation.yield()
                for await _ in AsyncStream<Void>.makeStream().stream {}
            },
            receive: { () throws(MCP.Client.Error) in try await peer.transport.receive() },
            close: { peer.hangUp() }
        )
        try await Self.run(over: transport, Self.settings(), clock: clock) { client throws(MCP.Client.Error) in
            await #expect(throws: MCP.Client.Error.expired) { try await client.tools(options: MCP.Client.Options(limit: .after(.seconds(5)))) }
            for await _ in telling.stream { break }
        }
    }

    @Test
    func `progress of a call that was given up is not told`() async throws {
        let clock = Told()
        let seen = Log<Double>()
        let peer = Peer.legacy("2025-11-25") { message, peer in
            switch String(message.method) {
            case "tools/call": await clock.pass(.seconds(5))

            case "tools/list":
                let call = peer.heard.first { String($0.method) == "tools/call" }?.params["_meta"].progressToken.serialize() ?? "0"
                peer.say(#"{"jsonrpc":"2.0","method":"notifications/progress","params":{"progressToken":\#(call),"progress":1}}"#)
                peer.reply(to: message, #"{"tools":[]}"#)

            default: return
            }
        }
        try await Self.run(peer, clock: clock) { client throws(MCP.Client.Error) in
            await #expect(throws: MCP.Client.Error.expired) {
                try await client.call(
                    MCP.Tool.Call(name: "slow"),
                    options: MCP.Client.Options(limit: .after(.seconds(5)), progress: { progress in seen.append(progress.progress) })
                )
            }
            _ = try await client.tools()
        }
        #expect(seen.all.isEmpty)
    }

    @Test
    func `while hands are shaken the server may ask, and afterwards it says only what their revision has`() async throws {
        let notices = Log<MCP.Client.Notice>()
        let peer = Peer { message, peer in
            switch String(message.method) {
            case "server/discover": peer.refuse(message, code: -32601)
            case "initialize": peer.say(#"{"jsonrpc":"2.0","id":"q","method":"ping"}"#)

            case "tools/list":
                peer.say(#"{"jsonrpc":"2.0","method":"notifications/elicitation/complete","params":{"elicitationId":"e"}}"#)
                peer.reply(to: message, #"{"tools":[]}"#)

            default:
                guard String(message.id) == "q", let hello = peer.heard.first(where: { String($0.method) == "initialize" }) else { return }
                peer.reply(to: hello, #"{"protocolVersion":"2025-06-18","capabilities":{"tools":{}},"serverInfo":{"name":"o","version":"1"}}"#)
            }
        }
        _ = try await Self.run(peer, Self.settings { notice in notices.append(notice) }) { client throws(MCP.Client.Error) in try await client.tools() }
        #expect(notices.all.isEmpty)
    }
}
