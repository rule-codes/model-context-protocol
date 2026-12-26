#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import JSON
    import JSON_RPC
    import Model_Context_Protocol
    import Model_Context_Protocol_Server
    import Testing

    extension Allocations {
        static let alone = ModelContextProtocol.Server.Context(withoutClientIn: .`2025-11-25`)
        static let shared = ModelContextProtocol.Server.Instance(ModelContextProtocol.Server(name: "a", version: "1", tools: []))
        static let definition = ModelContextProtocol.Tool(name: "a", inputSchema: .null)
        static let tool = ModelContextProtocol.Server.Tool(definition: definition) { _ in
            ModelContextProtocol.Tool.Call.Result(content: [])
        }

        @Test
        func `a connection is itself and its place in the server`() {
            Self.record("ModelContextProtocol.Server.Connection.init(to:send:)", expected: 2) {
                Benchmark.consume(ModelContextProtocol.Server.Connection(to: Self.shared, send: { _ in }))
            }
        }

        @Test
        func `a line that is no message is refused in one text`() {
            let connection = ModelContextProtocol.Server.Connection(to: Self.shared, send: { _ in })
            Self.record("ModelContextProtocol.Server.Connection.receive(_:)", expected: 7) { connection.receive("a") }
        }

        @Test
        func `a change of the server compares its lists`() {
            let alone = ModelContextProtocol.Server.Instance(ModelContextProtocol.Server(name: "a", version: "1", tools: []))
            Self.record("ModelContextProtocol.Server.Instance.update(_:)", expected: 1) { alone.update { _ in } }
        }

        @Test
        func `a tool of a function holds it in one closure`() {
            Self.record("ModelContextProtocol.Server.Tool.init(definition:call:)", expected: 1) {
                Benchmark.consume(
                    ModelContextProtocol.Server.Tool(definition: Self.definition) { _ in ModelContextProtocol.Tool.Call.Result(content: []) }
                )
            }
        }

        @Test
        func `a tool of a schema holds its function in one closure`() {
            Self.record(
                "ModelContextProtocol.Server.Tool.init(name: String, description: String, input: JSON, environment: Environment, call: (JSON) async -> ModelContextProtocol.Tool.Call.Result)",
                expected: 1
            ) {
                Benchmark.consume(
                    ModelContextProtocol.Server.Tool(name: "a", description: "b", input: .null, environment: .unmodified) { _ in
                        ModelContextProtocol.Tool.Call.Result(content: [])
                    }
                )
            }
        }

        @Test
        func `a tool's function without a client is one closure`() {
            Self.record("ModelContextProtocol.Server.Tool.call", expected: 2) { Benchmark.consume(Self.tool.call) }
        }

        @Test
        func `a resource of a text holds its function in one closure`() {
            let definition = ModelContextProtocol.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "a:b"), name: "a")
            Self.record("ModelContextProtocol.Server.Resource.init(definition:text:)", expected: 1) {
                Benchmark.consume(ModelContextProtocol.Server.Resource(definition: definition) { _ in "a" })
            }
        }

        @Test
        func `a question to no client is an error that says so`() {
            let sampling = ModelContextProtocol.Sampling.CreateMessage(messages: [], maxTokens: 1)
            let elicitation = ModelContextProtocol.Elicitation.Create(message: "a", mode: .url("a:b"))
            Self.record("ModelContextProtocol.Server.Context.roots(as:)", expected: 4) {
                do throws(JSONRPC.Error) { Benchmark.consume(try await Self.alone.roots()) } catch {}
            }
            Self.record("ModelContextProtocol.Server.Context.sample(_:as:)", expected: 4) {
                do throws(JSONRPC.Error) { Benchmark.consume(try await Self.alone.sample(sampling)) } catch {}
            }
            Self.record("ModelContextProtocol.Server.Context.elicit(_:as:)", expected: 4) {
                do throws(JSONRPC.Error) { Benchmark.consume(try await Self.alone.elicit(elicitation)) } catch {}
            }
        }
    }
#endif
