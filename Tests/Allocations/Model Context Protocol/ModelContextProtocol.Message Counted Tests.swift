#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import IETF_RFC_3339
    import IETF_RFC_3986
    import IETF_RFC_6838
    import IETF_RFC_8259
    import JSON_RPC
    import Model_Context_Protocol
    import Testing

    extension Allocations {
        @Test
        func `a capability message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Annotations()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Annotations.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Capabilities.Client()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Client.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Capabilities.Elicitation()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Elicitation.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Capabilities.Missing(requiredCapabilities: MCP.Capabilities.Client())
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Missing.value(in:)", expected: 2) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Capabilities.Prompts()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Prompts.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Capabilities.Resources()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Resources.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Capabilities.Roots()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Roots.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Capabilities.Sampling()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Sampling.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Capabilities.Server()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Capabilities.Server.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Discover()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Discover.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Discover.Result(supportedVersions: [revision], capabilities: MCP.Capabilities.Server())
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Discover.Result.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Empty()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Empty.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Initialize(protocolVersion: revision, capabilities: MCP.Capabilities.Client(), clientInfo: MCP.Implementation(name: "a", version: "a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Initialize.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Initialized()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Initialized.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Meta()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Meta.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Ping()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Ping.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Version.Unsupported(supported: [revision], requested: revision)
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Version.Unsupported.value(in:)", expected: 2) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a content message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Completion.Argument(name: "a", value: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Completion.Argument.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Completion.Context()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Completion.Context.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Completion.Reference.prompt(name: "a", title: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Completion.Reference.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Completion.Values(values: ["a", "b"])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Completion.Values.value(in:)", expected: 2) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Completion.Result(completion: MCP.Completion.Values(values: ["a", "b"]))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Completion.Result.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Completion(reference: .prompt(name: "a", title: nil), argument: MCP.Completion.Argument(name: "a", value: "a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Completion.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Contents(uri: try IETF.RFC.`3986`.URI("file:///a"), body: .text("a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Contents.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Content.Embedded(resource: MCP.Resource.Contents(uri: try IETF.RFC.`3986`.URI("file:///a"), body: .text("a")))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Content.Embedded.value(in:)", expected: 2) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Content.Media(data: "a", mimeType: try IETF.RFC.`6838`.MediaType("image/png"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Content.Media.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Content.Text("a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Content.Text.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Icon(source: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Icon.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Failure(id: .null, error: JSONRPC.Error(code: .resourceNotFound, message: "a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Failure.value(in:)", expected: 2) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a elicitation message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Elicitation.Complete(elicitationID: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Elicitation.Complete.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Elicitation.Create(message: "a", mode: .form(MCP.Elicitation.Schema(properties: ["a": MCP.Elicitation.Property(kind: .string())])))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Elicitation.Create.value(in:)", expected: 4) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Elicitation.Create.Result(action: .accept)
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Elicitation.Create.Result.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Elicitation.Option(value: "a", title: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Elicitation.Option.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Elicitation.Property(kind: .string())
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Elicitation.Property.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Elicitation.Required(elicitations: [MCP.Elicitation.Create(message: "a", mode: .form(MCP.Elicitation.Schema(properties: [:])))])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Elicitation.Required.value(in:)", expected: 4) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Elicitation.Schema(properties: ["a": MCP.Elicitation.Property(kind: .string())])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Elicitation.Schema.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a input message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Input.Reply<MCP.Annotations>.complete(MCP.Annotations())
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Input.Reply.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Input.Request.sampling(
                    MCP.Sampling.CreateMessage(messages: [MCP.Sampling.Message(role: .user, content: .block(.content(.text(MCP.Content.Text("a")))))], maxTokens: 1)
                )
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Input.Request.value(in:)", expected: 7) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Input.Required(state: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Input.Required.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Input.Response.sampling(MCP.Sampling.CreateMessage.Result(role: .user, content: .block(.content(.text(MCP.Content.Text("a")))), model: "a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Input.Response.value(in:)", expected: 5) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Logging.Message(level: .debug, data: .null)
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Logging.Message.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Logging.SetLevel(level: .debug)
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Logging.SetLevel.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Progress(token: .string("a"), progress: 1.5)
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Progress.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a prompt message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt(name: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt.Argument(name: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.Argument.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt.Get(name: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.Get.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt.Get.Result(messages: [MCP.Prompt.Message(role: .user, content: MCP.Content.text(MCP.Content.Text("a")))])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.Get.Result.value(in:)", expected: 6) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt.List()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.List.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt.List.Result(prompts: [MCP.Prompt(name: "a")])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.List.Result.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt.ListChanged()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.ListChanged.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Prompt.Message(role: .user, content: MCP.Content.text(MCP.Content.Text("a")))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Prompt.Message.value(in:)", expected: 4) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a resource message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource(uri: try IETF.RFC.`3986`.URI("file:///a"), name: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.List()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.List.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.List.Result(resources: [MCP.Resource(uri: try IETF.RFC.`3986`.URI("file:///a"), name: "a")])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.List.Result.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.ListChanged()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.ListChanged.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Read(uri: try IETF.RFC.`3986`.URI("file:///a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Read.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Read.Result(contents: [MCP.Resource.Contents(uri: try IETF.RFC.`3986`.URI("file:///a"), body: .text("a"))])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Read.Result.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Subscribe(uri: try IETF.RFC.`3986`.URI("file:///a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Subscribe.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Template(uriTemplate: "a", name: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Template.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Template.List()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Template.List.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Template.List.Result(resourceTemplates: [MCP.Resource.Template(uriTemplate: "a", name: "a")])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Template.List.Result.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Unsubscribe(uri: try IETF.RFC.`3986`.URI("file:///a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Unsubscribe.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Resource.Updated(uri: try IETF.RFC.`3986`.URI("file:///a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Resource.Updated.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Root(uri: try IETF.RFC.`3986`.URI("file:///a"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Root.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Root.List()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Root.List.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Root.List.Result(roots: [MCP.Root(uri: try IETF.RFC.`3986`.URI("file:///a"))])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Root.List.Result.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Root.ListChanged()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Root.ListChanged.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a sampling message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Block.content(.text(MCP.Content.Text("a")))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Block.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Choice()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Choice.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.CreateMessage(messages: [MCP.Sampling.Message(role: .user, content: .block(.content(.text(MCP.Content.Text("a")))))], maxTokens: 1)
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.CreateMessage.value(in:)", expected: 6) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.CreateMessage.Result(role: .user, content: .block(.content(.text(MCP.Content.Text("a")))), model: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.CreateMessage.Result.value(in:)", expected: 4) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Hint()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Hint.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Message(role: .user, content: .block(.content(.text(MCP.Content.Text("a")))))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Message.value(in:)", expected: 4) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Message.Body.block(.content(.text(MCP.Content.Text("a"))))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Message.Body.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Outcome(toolUseID: "a", content: [.text(MCP.Content.Text("a"))])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Outcome.value(in:)", expected: 5) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Preferences()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Preferences.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Sampling.Use(id: "a", name: "a", input: IETF.RFC.`8259`.Object())
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Sampling.Use.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a subscription message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Subscription.Acknowledged(notifications: MCP.Subscription.Filter())
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Subscription.Acknowledged.value(in:)", expected: 2) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Subscription.Filter()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Subscription.Filter.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2026-07-28"
                let message = MCP.Subscription.Listen(notifications: MCP.Subscription.Filter())
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Subscription.Listen.value(in:)", expected: 2) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a task and tool message allocates the arrays its JSON is built in`() throws {
            typealias MCP = ModelContextProtocol
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task(id: "a", status: .working, createdAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"), lastUpdatedAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"))
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.Cancel(taskID: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.Cancel.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.Changed(
                    task: MCP.Task(id: "a", status: .working, createdAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"), lastUpdatedAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"))
                )
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.Changed.value(in:)", expected: 3) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.Created(
                    task: MCP.Task(id: "a", status: .working, createdAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"), lastUpdatedAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"))
                )
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.Created.value(in:)", expected: 4) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.Get(taskID: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.Get.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.List()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.List.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.List.Result(tasks: [
                    MCP.Task(id: "a", status: .working, createdAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"), lastUpdatedAt: try IETF.RFC.`3339`.DateTime("2026-12-25T00:00:00Z"))
                ])
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.List.Result.value(in:)", expected: 5) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.Metadata()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.Metadata.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Task.Payload(taskID: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Task.Payload.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Tool.Annotations()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Tool.Annotations.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Tool.Call(name: "a")
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Tool.Call.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Tool.Execution()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Tool.Execution.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Tool.List()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Tool.List.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
            do {
                let revision: MCP.Version = "2025-11-25"
                let message = MCP.Tool.ListChanged()
                _ = try message.value(in: revision)
                Self.record("ModelContextProtocol.Tool.ListChanged.value(in:)", expected: 1) {
                    do { Benchmark.consume(try message.value(in: revision)) } catch {}
                }
            }
        }

        @Test
        func `a response writes its answer as its value is written`() throws {
            typealias MCP = ModelContextProtocol
            let revision: MCP.Version = "2025-11-25"
            let answer = MCP.Completion.Result(completion: MCP.Completion.Values(values: ["a", "b"]))
            _ = try MCP.Completion.response(answer, id: .null, in: revision)
            Self.record("ModelContextProtocol.Request.response(_:id:in:)", expected: 3) {
                do { Benchmark.consume(try MCP.Completion.response(answer, id: .null, in: revision)) } catch {}
            }
        }
    }
#endif
