import Clock_Concurrency
import IETF_RFC_6570
import IETF_RFC_8259
import JSON
import Model_Context_Protocol_Client
import Model_Context_Protocol_Server
import Testing
import Time

@Suite
struct `ModelContextProtocol.Client.run Tests` {
    typealias Fixture = `ModelContextProtocol.Client Tests`

    static func tool(_ name: String, _ answer: @escaping MCP.Server.Tool.Answer) -> MCP.Server.Tool {
        MCP.Server.Tool(definition: MCP.Tool(name: name, inputSchema: ["type": "object"]), answer: answer)
    }

    static func resource(_ name: String) -> MCP.Server.Resource {
        MCP.Server.Resource(definition: MCP.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "note://\(name)"), name: name)) { _ in "the text of \(name)" }
    }

    static func prompt(_ name: String) -> MCP.Server.Prompt {
        MCP.Server.Prompt(definition: MCP.Prompt(name: name, arguments: [MCP.Prompt.Argument(name: "who", isRequired: true)])) { arguments, _ in
            MCP.Prompt.Get.Result(messages: [MCP.Prompt.Message(role: .user, content: .text(MCP.Content.Text("Greet \(arguments["who"] ?? "")")))])
        }
    }

    static func server(
        _ version: MCP.Version,
        tools: [MCP.Server.Tool] = [tool("none") { _, _ in .failure("none") }]
    ) throws -> MCP.Server {
        MCP.Server(
            info: MCP.Implementation(name: "own", version: "1"),
            tools: tools,
            resources: ["one", "two", "three"].map(resource),
            templates: [
                try MCP.Server.Resource.Template(try IETF.RFC.`6570`.Template("user://{name}"), name: "user") { uri, values, _ in
                    MCP.Resource.Read.Result(contents: [MCP.Resource.Contents(uri: uri, body: .text("I am \(values["name"] ?? "")"))])
                }
            ],
            prompts: ["greet", "praise", "thank"].map(prompt),
            completions: [
                MCP.Server.Completion(of: "who", in: .prompt(name: "greet", title: nil)) { typed, _, _ in
                    ["ann", "anton", "bea"].filter { $0.hasPrefix(typed) }
                }
            ],
            logs: true,
            page: 2,
            versions: [version]
        )
    }

    static func run<Value>(
        _ host: MCP.Server.Instance,
        _ settings: MCP.Client.Settings = Fixture.settings(),
        clock: some Swift::Clock<Duration> = Clock.Test(),
        _ body: (MCP.Client) async throws(MCP.Client.Error) -> Value
    ) async throws(MCP.Client.Error) -> Value {
        try await Fixture.run(over: transport(to: host), settings, clock: clock, body)
    }

    static func transport(to host: MCP.Server.Instance) -> MCP.Client.Transport {
        let (lines, feed) = AsyncStream.makeStream(of: String.self)
        let connection = MCP.Server.Connection(to: host) { feed.yield($0) }
        return MCP.Client.Transport(
            send: { message throws(MCP.Client.Error) in connection.receive(JSON(message).serialize()) },
            receive: { () throws(MCP.Client.Error) in
                for await line in lines {
                    do { return IETF.RFC.`8259`.Value(try JSON.parse(line)) } catch { preconditionFailure("not JSON: \(line)") }
                }
                return nil
            },
            close: {
                connection.close()
                feed.finish()
            }
        )
    }
}

extension `ModelContextProtocol.Client.run Tests` {
    @Test(arguments: MCP.Version.all)
    func `resources and templates are listed and read`(version: MCP.Version) async throws {
        try await Self.run(MCP.Server.Instance(try Self.server(version))) { client throws(MCP.Client.Error) in
            #expect(client.agreement.version == version)
            #expect(try await client.resources().map(\.name) == ["one", "two", "three"])
            #expect(try await client.templates().map(\.uriTemplate) == ["user://{name}"])
            #expect(try await client.read(MCP.Resource.Read(uri: IETF.RFC.`3986`.URI(unchecked: "note://two"))).contents.map(\.body) == [.text("the text of two")])
            #expect(try await client.read(MCP.Resource.Read(uri: IETF.RFC.`3986`.URI(unchecked: "user://ann"))).contents.map(\.body) == [.text("I am ann")])
        }
    }

    @Test(arguments: MCP.Version.all)
    func `prompts are listed, filled in and completed`(version: MCP.Version) async throws {
        try await Self.run(MCP.Server.Instance(try Self.server(version))) { client throws(MCP.Client.Error) in
            #expect(try await client.prompts().map(\.name) == ["greet", "praise", "thank"])
            let filled = try await client.prompt(MCP.Prompt.Get(name: "greet", arguments: ["who": "Ann"]))
            #expect(filled.messages.map(\.content) == [.text(MCP.Content.Text("Greet Ann"))])
            let completion = MCP.Completion(reference: .prompt(name: "greet", title: nil), argument: .init(name: "who", value: "an"))
            #expect(try await client.complete(completion).values == ["ann", "anton"])
        }
    }

    @Test(arguments: MCP.Version.all)
    func `a resource that is not there is refused`(version: MCP.Version) async throws {
        let host = MCP.Server.Instance(try Self.server(version))
        let error = await #expect(throws: MCP.Client.Error.self) {
            try await Self.run(host) { client throws(MCP.Client.Error) in try await client.read(MCP.Resource.Read(uri: IETF.RFC.`3986`.URI(unchecked: "note://none"))) }
        }
        guard case .refused(let refusal) = error else {
            Issue.record("not refused: \(String(describing: error))")
            return
        }
        #expect(refusal.data?["uri"]?.string == "note://none")
    }

    @Test(arguments: MCP.Version.all)
    func `a server of tools is not asked for the rest`(version: MCP.Version) async throws {
        let server = MCP.Server(info: Fixture.info, tools: [Self.tool("none") { _, _ in .failure("none") }], versions: [version])
        try await Self.run(MCP.Server.Instance(server)) { client throws(MCP.Client.Error) in
            await #expect(throws: MCP.Client.Error.unoffered(.resourcesList)) { try await client.resources() }
            await #expect(throws: MCP.Client.Error.unoffered(.promptsList)) { try await client.prompts() }
        }
    }
}

extension `ModelContextProtocol.Client.run Tests` {
    static func text(_ text: String) -> MCP.Sampling.Message.Body { .block(.content(.text(MCP.Content.Text(text)))) }

    static let answers = MCP.Client.Answers(
        sampling: { question throws(JSONRPC.Error) in
            MCP.Sampling.CreateMessage.Result(role: .assistant, content: text("hi"), model: "model of \(question.maxTokens)")
        },
        elicitation: { question throws(JSONRPC.Error) in
            MCP.Elicitation.Create.Result(action: .accept, content: ["name": .string("\(question.message) Ann")])
        },
        roots: { () throws(JSONRPC.Error) in [MCP.Root(uri: IETF.RFC.`3986`.URI(unchecked: "file:///a"))] }
    )

    @Test(arguments: MCP.Version.all)
    func `a call that asks for sampling and roots is answered`(version: MCP.Version) async throws {
        let tool = Self.tool("asks") { _, context throws(JSONRPC.Error) in
            let message = MCP.Sampling.Message(role: .user, content: Self.text("Say hi"))
            let reply = try await context.sample(MCP.Sampling.CreateMessage(messages: [message], maxTokens: 10))
            let roots = try await context.roots().map(\.uri.value)
            return MCP.Tool.Call.Result(content: [.text(MCP.Content.Text("\(reply.model), \(roots)"))])
        }
        let host = MCP.Server.Instance(try Self.server(version, tools: [tool]))
        try await Self.run(host, Fixture.settings(answers: Self.answers)) { client throws(MCP.Client.Error) in
            let result = try await client.call(MCP.Tool.Call(name: "asks"))
            #expect(result.content == [.text(MCP.Content.Text(#"model of 10, ["file:///a"]"#))])
        }
    }

    @Test(arguments: MCP.Version.all.filter { $0 >= .`2025-06-18` })
    func `a call that asks the user is answered`(version: MCP.Version) async throws {
        let tool = Self.tool("asks") { _, context throws(JSONRPC.Error) in
            let schema = MCP.Elicitation.Schema(properties: ["name": MCP.Elicitation.Property(kind: .string())])
            let reply = try await context.elicit(MCP.Elicitation.Create(message: "Who?", mode: .form(schema)))
            return MCP.Tool.Call.Result(content: [.text(MCP.Content.Text(reply.content?["name"]?.string ?? "nobody"))])
        }
        let host = MCP.Server.Instance(try Self.server(version, tools: [tool]))
        try await Self.run(host, Fixture.settings(answers: Self.answers)) { client throws(MCP.Client.Error) in
            #expect(try await client.call(MCP.Tool.Call(name: "asks")).content == [.text(MCP.Content.Text("Who? Ann"))])
        }
    }
}

extension `ModelContextProtocol.Client.run Tests` {
    @Test(arguments: MCP.Version.all)
    func `progress and log messages of a call arrive before its answer`(version: MCP.Version) async throws {
        let tool = Self.tool("steps") { _, context throws(JSONRPC.Error) in
            context.progress(1, of: 2)
            context.log(.info, "quiet")
            context.log(.error, "loud")
            context.progress(2, of: 2)
            return .failure("done")
        }
        let steps = Log<Double>()
        let notices = Log<MCP.Client.Notice>()
        let host = MCP.Server.Instance(try Self.server(version, tools: [tool]))
        try await Self.run(host, Fixture.settings { notices.append($0) }) { client throws(MCP.Client.Error) in
            var call = MCP.Tool.Call(name: "steps")
            if version.initializes {
                _ = try await client.ask(MCP.Logging.SetLevel(level: .error))
            } else {
                call.meta = MCP.Meta(logLevel: .error)
            }
            _ = try await client.call(call, options: MCP.Client.Options { steps.append($0.progress) })
        }
        #expect(steps.all == [1, 2])
        let messages = notices.all.compactMap { notice -> IETF.RFC.`8259`.Value? in
            guard case .message(let message) = notice else { return nil }
            return message.data
        }
        #expect(messages == ["loud"])
    }

    static func waiting(
        _ started: AsyncStream<Void>.Continuation,
        _ stopped: AsyncStream<Void>.Continuation
    ) -> MCP.Server.Tool {
        tool("waits") { _, _ in
            let never = AsyncStream.makeStream(of: Void.self)
            started.yield()
            for await _ in never.stream {}
            withExtendedLifetime(never.continuation) {}
            stopped.yield()
            return .failure("stopped")
        }
    }

    @Test(arguments: MCP.Version.all)
    func `a cancelled call is stopped at the server`(version: MCP.Version) async throws {
        let started = AsyncStream.makeStream(of: Void.self)
        let stopped = AsyncStream.makeStream(of: Void.self)
        let tool = Self.waiting(started.continuation, stopped.continuation)
        let host = MCP.Server.Instance(try Self.server(version, tools: [tool]))
        try await Self.run(host) { client throws(MCP.Client.Error) in
            let call = Task { () async -> MCP.Client.Error? in
                do throws(MCP.Client.Error) {
                    _ = try await client.call(MCP.Tool.Call(name: "waits"))
                    return nil
                } catch {
                    return error
                }
            }
            for await _ in started.stream { break }
            call.cancel()
            #expect(await call.value == .cancelled)
            for await _ in stopped.stream { break }
            #expect(try await client.tools().count == 1)
        }
    }

    @Test(arguments: MCP.Version.all)
    func `a call past its time limit is stopped at the server`(version: MCP.Version) async throws {
        let clock = Told()
        let started = AsyncStream.makeStream(of: Void.self)
        let stopped = AsyncStream.makeStream(of: Void.self)
        let tool = Self.waiting(started.continuation, stopped.continuation)
        let host = MCP.Server.Instance(try Self.server(version, tools: [tool]))
        try await Self.run(host, clock: clock) { client throws(MCP.Client.Error) in
            async let passed: Void = clock.pass(.seconds(7))
            await #expect(throws: MCP.Client.Error.expired) {
                try await client.call(MCP.Tool.Call(name: "waits"), options: MCP.Client.Options(limit: .after(.seconds(7))))
            }
            await passed
            for await _ in stopped.stream { break }
        }
    }
}

extension `ModelContextProtocol.Client.run Tests` {
    static func change(_ host: MCP.Server.Instance) {
        host.update { server in
            server.tools.append(tool("new") { _, _ in .failure("new") })
            server.prompts.append(prompt("new"))
            server.resources.append(resource("new"))
        }
        host.tell(MCP.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "note://one")))
        host.tell(MCP.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "note://two")))
    }

    static func name(_ notice: MCP.Client.Notice) -> String {
        switch notice {
        case .tools: "tools"
        case .prompts: "prompts"
        case .resources: "resources"
        case .resource(let updated): updated.uri.value
        case .listening: "listening"
        case .message, .elicitation, .task: "other"
        }
    }

    @Test(arguments: MCP.Version.all.filter { $0.initializes })
    func `changes are told to the client that subscribed, until it no longer wants them`(version: MCP.Version) async throws {
        let notices = Log<MCP.Client.Notice>()
        let host = MCP.Server.Instance(try Self.server(version))
        try await Self.run(host, Fixture.settings { notices.append($0) }) { client throws(MCP.Client.Error) in
            _ = try await client.ask(MCP.Resource.Subscribe(uri: IETF.RFC.`3986`.URI(unchecked: "note://one")))
            Self.change(host)
            #expect(try await client.tools().map(\.name) == ["none", "new"])
            #expect(Set(notices.all.map(Self.name)) == ["tools", "prompts", "resources", "note://one"])
            let told = notices.all.count
            _ = try await client.ask(MCP.Resource.Unsubscribe(uri: IETF.RFC.`3986`.URI(unchecked: "note://one")))
            host.tell(MCP.Resource.Updated(uri: IETF.RFC.`3986`.URI(unchecked: "note://one")))
            _ = try await client.ask(MCP.Ping())
            #expect(notices.all.count == told)
        }
    }

    @Test
    func `the newest revision tells what the client listens to, until the server closes`() async throws {
        let (heard, feed) = AsyncStream.makeStream(of: MCP.Client.Notice.self)
        let host = MCP.Server.Instance(try Self.server(.`2026-07-28`))
        let changing = Task {
            var names: Set<String> = []
            for await notice in heard {
                names.insert(Self.name(notice))
                if case .listening = notice { Self.change(host) }
                if case .resource = notice { break }
            }
            host.close()
            return names
        }
        try await Self.run(host, Fixture.settings { feed.yield($0) }) { client throws(MCP.Client.Error) in
            try await client.listen(to: MCP.Subscription.Filter(toolsListChanged: true, resourceSubscriptions: ["note://one"]))
        }
        #expect(await changing.value == ["listening", "tools", "note://one"])
    }
}

extension `ModelContextProtocol.Client.run Tests` {
    @Test
    func `a call becomes a task that is listed, awaited and cancelled`() async throws {
        let started = AsyncStream.makeStream(of: Void.self)
        let stopped = AsyncStream.makeStream(of: Void.self)
        var tools = [
            Self.tool("quick") { _, _ in MCP.Tool.Call.Result(value: .object([("done", true)])) },
            Self.waiting(started.continuation, stopped.continuation),
        ]
        for index in tools.indices { tools[index].definition.execution = MCP.Tool.Execution(taskSupport: .optional) }
        var server = try Self.server(.`2025-11-25`, tools: tools)
        let names = Log<Void>()
        server.tasks = MCP.Server.Tasks(
            now: { Time.Instant(secondsSinceUnixEpoch: 1_700_000_000) },
            unguessable: {
                names.append(())
                return "task-\(names.all.count)"
            }
        )
        try await Self.run(MCP.Server.Instance(server)) { client throws(MCP.Client.Error) in
            #expect(await Self.task(client, "quick") == "task-1")
            let payload = try await client.ask(MCP.Task.Payload(taskID: "task-1"))
            #expect(payload.other["structuredContent"]?["done"] == true)
            #expect(try await client.ask(MCP.Task.Get(taskID: "task-1")).status == .completed)
            #expect(await Self.task(client, "waits") == "task-2")
            #expect(Set(try await client.ask(MCP.Task.List()).tasks.map(\.id)) == ["task-1", "task-2"])
            for await _ in started.stream { break }
            #expect(try await client.ask(MCP.Task.Cancel(taskID: "task-2")).status == .cancelled)
            for await _ in stopped.stream { break }
        }
    }

    static func task(_ client: MCP.Client, _ name: String) async -> String? {
        do throws(MCP.Client.Error) {
            _ = try await client.call(MCP.Tool.Call(name: name, task: MCP.Task.Metadata(timeToLive: .seconds(1))))
            return nil
        } catch {
            guard case .task(let created) = error else { return nil }
            return created.task.id
        }
    }
}
