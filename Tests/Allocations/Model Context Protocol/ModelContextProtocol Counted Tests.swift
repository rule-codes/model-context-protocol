#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_8259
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

        @Test
        func `MCP requests and lists are read from and built into values`() throws {
            typealias MCP = ModelContextProtocol
            let schema: IETF.RFC.`8259`.Value = .object(IETF.RFC.`8259`.Object())
            let tool = MCP.Tool(name: "a", inputSchema: schema)
            let list = MCP.Tool.List.Result(tools: [tool])
            let params: IETF.RFC.`8259`.Value? = .object(IETF.RFC.`8259`.Object())
            Self.record("ModelContextProtocol.Tool.value", expected: 1) {
                Benchmark.consume(tool.value)
            }
            Self.record("ModelContextProtocol.Tool.List.Result.init(tools:nextCursor:)", expected: 0) {
                Benchmark.consume(MCP.Tool.List.Result(tools: [tool]))
            }
            Self.record("ModelContextProtocol.Tool.List.Result.value", expected: 3) {
                Benchmark.consume(list.value)
            }
            Self.record("ModelContextProtocol.Tool.Call.init(_:)", expected: 0) {
                do { Benchmark.consume(try MCP.Tool.Call(params)) } catch {}
            }
            Self.record("ModelContextProtocol.Initialize.Parameters.init(_:)", expected: 0) {
                do { Benchmark.consume(try MCP.Initialize.Parameters(params)) } catch {}
            }
        }
    }
#endif
