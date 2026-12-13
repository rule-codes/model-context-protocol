#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Model_Context_Protocol
    import Testing

    extension Allocations {
        @Test
        func `MCP values build one array per object and list`() {
            typealias MCP = ModelContextProtocol
            let tools = MCP.Capabilities.Tools()
            let content = MCP.Content.text("hello")
            let implementation = MCP.Implementation(name: "rule", version: "1.0")
            let initialized = MCP.Initialize.Result(
                protocolVersion: "2025-11-25",
                capabilities: MCP.Capabilities(tools: tools),
                serverInfo: implementation
            )
            let called = MCP.Tool.Call.Result(content: [content])
            Self.record("ModelContextProtocol.Capabilities.Tools.value", expected: 1) {
                Benchmark.consume(tools.value)
            }
            Self.record("ModelContextProtocol.Content.value", expected: 1) {
                Benchmark.consume(content.value)
            }
            Self.record("ModelContextProtocol.Implementation.value", expected: 1) {
                Benchmark.consume(implementation.value)
            }
            Self.record("ModelContextProtocol.Initialize.Result.value", expected: 4) {
                Benchmark.consume(initialized.value)
            }
            Self.record("ModelContextProtocol.Tool.Call.Result.value", expected: 3) {
                Benchmark.consume(called.value)
            }
        }
    }
#endif
