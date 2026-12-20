#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import JSON
    import Model_Context_Protocol
    import Model_Context_Protocol_Server
    import Testing

    extension Allocations {
        static let parameter = ModelContextProtocol.Server.Parameter(name: "a", schema: .string)
        static let parameters = [parameter]
        static let empty = ModelContextProtocol.Server.Empty.Coder()

        @Test
        func `failure builds its error object, its text and its structured value`() {
            Self.record("ModelContextProtocol.Tool.Call.Result.failure(_:)", expected: 4) {
                Benchmark.consume(ModelContextProtocol.Tool.Call.Result.failure("a"))
            }
        }

        @Test
        func `a parameter's json is its schema's object`() {
            Self.record("ModelContextProtocol.Server.Parameter.json", expected: 1) { Benchmark.consume(Self.parameter.json) }
        }

        @Test
        func `a schema's json builds one object`() {
            Self.record("ModelContextProtocol.Server.Schema.json", expected: 1) { Benchmark.consume(ModelContextProtocol.Server.Schema.string.json) }
        }

        @Test
        func `the schema of parameters builds its properties, its required names and the object`() {
            Self.record("Swift.Array.schema", expected: 9) { Benchmark.consume(Self.parameters.schema) }
        }
    }
#endif
