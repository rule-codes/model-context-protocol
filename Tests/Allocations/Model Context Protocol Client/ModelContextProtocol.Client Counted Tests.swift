#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_3986
    import IETF_RFC_8259
    import Model_Context_Protocol
    import Model_Context_Protocol_Client
    import Testing

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `completing writes a request and reads its answer`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Completion.Result(completion: MCP.Completion.Values(values: ["a"])).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.ask(MCP.Completion(reference: .prompt(name: "a", title: nil), argument: MCP.Completion.Argument(name: "a", value: "a")))
            await Self.record("ModelContextProtocol.Client.ask(_:options:)", expected: 9) {
                do { Benchmark.consume(try await client.ask(MCP.Completion(reference: .prompt(name: "a", title: nil), argument: MCP.Completion.Argument(name: "a", value: "a")))) } catch {}
            }
            _ = try await client.complete(MCP.Completion(reference: .prompt(name: "a", title: nil), argument: MCP.Completion.Argument(name: "a", value: "a")))
            await Self.record("ModelContextProtocol.Client.complete(_:options:)", expected: 10) {
                do { Benchmark.consume(try await client.complete(MCP.Completion(reference: .prompt(name: "a", title: nil), argument: MCP.Completion.Argument(name: "a", value: "a")))) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `listing tools writes a request and gathers its pages`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Tool.List.Result(tools: [MCP.Tool(name: "a", inputSchema: .object(IETF.RFC.`8259`.Object()))]).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.tools()
            await Self.record("ModelContextProtocol.Client.tools(options:)", expected: 9) {
                do { Benchmark.consume(try await client.tools()) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `listing resources writes a request and gathers its pages`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Resource.List.Result(resources: [MCP.Resource(uri: try IETF.RFC.`3986`.URI("file:///a"), name: "a")]).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.resources()
            await Self.record("ModelContextProtocol.Client.resources(options:)", expected: 11) {
                do { Benchmark.consume(try await client.resources()) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `listing templates writes a request and gathers its pages`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Resource.Template.List.Result(resourceTemplates: [MCP.Resource.Template(uriTemplate: "a", name: "a")]).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.templates()
            await Self.record("ModelContextProtocol.Client.templates(options:)", expected: 9) {
                do { Benchmark.consume(try await client.templates()) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `listing prompts writes a request and gathers its pages`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Prompt.List.Result(prompts: [MCP.Prompt(name: "a")]).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.prompts()
            await Self.record("ModelContextProtocol.Client.prompts(options:)", expected: 9) {
                do { Benchmark.consume(try await client.prompts()) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `calling a tool writes a request and reads its answer`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Tool.Call.Result(content: []).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.call(MCP.Tool.Call(name: "a"))
            await Self.record("ModelContextProtocol.Client.call(_:options:)", expected: 6) {
                do { Benchmark.consume(try await client.call(MCP.Tool.Call(name: "a"))) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `reading a resource writes a request and reads its answer`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Resource.Read.Result(contents: []).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.read(MCP.Resource.Read(uri: try IETF.RFC.`3986`.URI("file:///a")))
            await Self.record("ModelContextProtocol.Client.read(_:options:)", expected: 8) {
                do { Benchmark.consume(try await client.read(MCP.Resource.Read(uri: try IETF.RFC.`3986`.URI("file:///a")))) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `getting a prompt writes a request and reads its answer`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Prompt.Get.Result(messages: []).value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.prompt(MCP.Prompt.Get(name: "a"))
            await Self.record("ModelContextProtocol.Client.prompt(_:options:)", expected: 6) {
                do { Benchmark.consume(try await client.prompt(MCP.Prompt.Get(name: "a"))) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `listening writes a request that carries the client`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2026-07-28"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Empty().value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.listen(to: MCP.Subscription.Filter())
            await Self.record("ModelContextProtocol.Client.listen(to:)", expected: 10) {
                do { Benchmark.consume(try await client.listen(to: MCP.Subscription.Filter())) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `telling writes a notification`() async throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let capabilities = MCP.Capabilities.Server(
                completions: IETF.RFC.`8259`.Object(),
                prompts: MCP.Capabilities.Prompts(),
                resources: MCP.Capabilities.Resources(),
                tools: MCP.Capabilities.Tools()
            )
            let reply = try MCP.Empty().value(in: revision)
            let client = MCP.Client(
                agreement: MCP.Client.Agreement(version: revision, capabilities: capabilities),
                info: MCP.Implementation(name: "a", version: "a"),
                exchange: { _, _ in reply },
                notify: { _ in }
            )
            _ = try await client.tell(MCP.Cancellation(requestID: .number(IETF.RFC.`8259`.Number(1))))
            await Self.record("ModelContextProtocol.Client.tell(_:)", expected: 3) {
                do { Benchmark.consume(try await client.tell(MCP.Cancellation(requestID: .number(IETF.RFC.`8259`.Number(1))))) } catch {}
            }
        }
    }
#endif
