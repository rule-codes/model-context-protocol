#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import JSON
    import Model_Context_Protocol
    import Model_Context_Protocol_Server
    import Testing

    extension Allocations {
        enum Direction: String, CaseIterable { case north, south }

        @Test
        func `a tool of parameters builds its parameters' schema and its definition`() {
            Self.record("ModelContextProtocol.Server.Tool.init(name:description:parameters:annotations:call:)", expected: 9) {
                Benchmark.consume(
                    ModelContextProtocol.Server.Tool(name: "a", description: "b", parameters: Self.parameters) { _ in
                        ModelContextProtocol.Tool.Call.Result(content: [])
                    }
                )
            }
        }

        @Test
        func `a tool of an input type builds its parameters' schema and its definition`() {
            Self.record(
                "ModelContextProtocol.Server.Tool.init(name: String, description: String, input: Input.Type, environment: Environment, call: (Input) async -> ModelContextProtocol.Tool.Call.Result)",
                expected: 3
            ) {
                Benchmark.consume(
                    ModelContextProtocol.Server.Tool(
                        name: "a",
                        description: "b",
                        input: ModelContextProtocol.Server.Empty.self,
                        environment: .unmodified
                    ) { _ in ModelContextProtocol.Tool.Call.Result(content: []) }
                )
            }
        }

        @Test
        func `a tool of an input and an output type builds its parameters' schema and its definition`() {
            Self.record(
                "ModelContextProtocol.Server.Tool.init(name: String, description: String, input: Input.Type, environment: Environment, layout: JSON.Layout, call: (Input) async throws(Failure) -> Output)",
                expected: 4
            ) {
                Benchmark.consume(
                    ModelContextProtocol.Server.Tool(
                        name: "a",
                        description: "b",
                        input: ModelContextProtocol.Server.Empty.self,
                        environment: .unmodified
                    ) { (_: ModelContextProtocol.Server.Empty) async throws(Never) -> ModelContextProtocol.Server.Empty in
                        ModelContextProtocol.Server.Empty()
                    }
                )
            }
        }

        @Test
        func `a result of a value serializes it and builds its structured value`() {
            let value: JSON = .object([("a", .string("b"))])
            Self.record("ModelContextProtocol.Tool.Call.Result.init(value:outcome:layout:)", expected: 4) {
                Benchmark.consume(ModelContextProtocol.Tool.Call.Result(value: value))
            }
        }

        @Test
        func `an empty coder's shape builds its empty list of members`() {
            Self.record("ModelContextProtocol.Server.Empty.Coder.shape", expected: 1) {
                Benchmark.consume(Self.empty.shape)
            }
        }

        @Test
        func `an empty coder parses an object`() {
            let bytes: [Byte] = Array("{}".utf8).map { Byte(bitPattern: $0) }
            Self.record("ModelContextProtocol.Server.Empty.Coder.parse(_:)", expected: 1) {
                let span = bytes.span
                var input = JSON.Span.Stream(span)
                do { Benchmark.consume(try Self.empty.parse(&input)) } catch {}
            }
        }

        @Test
        func `a choice of cases maps their raw values into an array`() {
            Self.record("ModelContextProtocol.Server.Schema.choice(of:)", expected: 6) {
                Benchmark.consume(ModelContextProtocol.Server.Schema.choice(of: Direction.self))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a server answers a ping line`() async {
            let server = ModelContextProtocol.Server(name: "a", version: "1", tools: [])
            Self.record("ModelContextProtocol.Server.respond(to:)", expected: 17) {
                Benchmark.consume(await server.respond(to: #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#))
            }
        }
    }
#endif
