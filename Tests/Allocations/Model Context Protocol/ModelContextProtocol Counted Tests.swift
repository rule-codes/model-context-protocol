#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_8259
    import Model_Context_Protocol
    import Testing

    extension Allocations {
        @Test
        func `MCP values build one array per object and list`() {
            typealias MCP = ModelContextProtocol
            let tools = MCP.Capabilities.Tools(listChanged: false)
            let content = MCP.Content.text(MCP.Content.Text("hello"))
            let implementation = MCP.Implementation(name: "rule", version: "1.0")
            let initialized = MCP.Initialize.Result(
                protocolVersion: "2025-11-25",
                capabilities: MCP.Capabilities.Server(tools: tools),
                serverInfo: implementation
            )
            let called = MCP.Tool.Call.Result(content: [content])
            Self.record("ModelContextProtocol.Capabilities.Tools.value(in:)", expected: 1) {
                do { Benchmark.consume(try tools.value(in: "2025-11-25")) } catch {}
            }
            Self.record("ModelContextProtocol.Content.value(in:)", expected: 3) {
                do { Benchmark.consume(try content.value(in: "2025-11-25")) } catch {}
            }
            Self.record("ModelContextProtocol.Implementation.value(in:)", expected: 1) {
                do { Benchmark.consume(try implementation.value(in: "2025-11-25")) } catch {}
            }
            Self.record("ModelContextProtocol.Initialize.Result.value(in:)", expected: 4) {
                do { Benchmark.consume(try initialized.value(in: "2025-11-25")) } catch {}
            }
            Self.record("ModelContextProtocol.Tool.Call.Result.value(in:)", expected: 5) {
                do { Benchmark.consume(try called.value(in: "2025-11-25")) } catch {}
            }
        }

        @Test
        func `MCP requests and lists are read from and built into values`() throws {
            typealias MCP = ModelContextProtocol
            let schema: IETF.RFC.`8259`.Value = .object(IETF.RFC.`8259`.Object())
            let tool = MCP.Tool(name: "a", inputSchema: schema)
            let list = MCP.Tool.List.Result(tools: [tool])
            let params: IETF.RFC.`8259`.Value? = .object(IETF.RFC.`8259`.Object())
            Self.record("ModelContextProtocol.Tool.value(in:)", expected: 1) {
                do { Benchmark.consume(try tool.value(in: "2025-11-25")) } catch {}
            }
            Self.record("ModelContextProtocol.Tool.List.Result.init(tools:nextCursor:)", expected: 1) {
                Benchmark.consume(MCP.Tool.List.Result(tools: [tool]))
            }
            Self.record("ModelContextProtocol.Tool.List.Result.value(in:)", expected: 3) {
                do { Benchmark.consume(try list.value(in: "2025-11-25")) } catch {}
            }
            Self.record("ModelContextProtocol.Tool.Call.init(_:in:)", expected: 0) {
                do { Benchmark.consume(try MCP.Tool.Call(params ?? .null, in: "2025-11-25")) } catch {}
            }
            Self.record("ModelContextProtocol.Initialize.init(_:in:)", expected: 1) {
                do { Benchmark.consume(try MCP.Initialize(params ?? .null, in: "2025-11-25")) } catch {}
            }
        }
    }
#endif
