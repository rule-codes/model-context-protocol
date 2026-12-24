#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_6454
    import IETF_RFC_9110
    import Model_Context_Protocol_Server
    import Model_Context_Protocol_Server_HTTP
    import Testing

    extension Allocations {
        @Test
        func `a gate keeps the closure it is made from`() {
            Self.record("ModelContextProtocol.Server.Gate.bearer(realm:accepts:)", expected: 1) {
                Benchmark.consume(ModelContextProtocol.Server.Gate.bearer(realm: "a") { _ in true })
            }
            Self.record("ModelContextProtocol.Server.Gate.origin(allows:)", expected: 1) {
                Benchmark.consume(ModelContextProtocol.Server.Gate.origin { _ in true })
            }
            let origins: [IETF.RFC.`6454`.Origin] = []
            Self.record("ModelContextProtocol.Server.Gate.origin(_:)", expected: 1) {
                Benchmark.consume(ModelContextProtocol.Server.Gate.origin(origins))
            }
        }

        @Test
        func `a gate is made from its refusal`() {
            Self.record("ModelContextProtocol.Server.Gate.init(refuse:)", expected: 1) {
                Benchmark.consume(ModelContextProtocol.Server.Gate { _ in nil })
            }
        }

        @Test
        func `a host keeps its server and its gates`() {
            let server = ModelContextProtocol.Server(name: "a", version: "1", tools: [])
            let gates: [ModelContextProtocol.Server.Gate] = []
            Self.record("ModelContextProtocol.Server.HTTP.init(server:gates:)", expected: 0) {
                Benchmark.consume(ModelContextProtocol.Server.HTTP(server: server, gates: gates))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a host answers a ping request`() async {
            let host = ModelContextProtocol.Server.HTTP(
                server: ModelContextProtocol.Server(name: "a", version: "1", tools: [])
            )
            let request = IETF.RFC.`9110`.Message.Request<[Byte]>(
                method: .post,
                target: .origin(path: ["mcp"], query: nil),
                headers: IETF.RFC.`9110`.Message.Headers([]),
                content: [Byte](utf8: #"{"jsonrpc":"2.0","id":1,"method":"ping"}"#)
            )
            Self.record("ModelContextProtocol.Server.HTTP.respond(to:)", expected: 29) {
                Benchmark.consume(await host.respond(to: request))
            }
            Self.record("ModelContextProtocol.Server.HTTP.answer(to:)", expected: 29) {
                Benchmark.consume(await host.answer(to: request))
            }
        }
    }
#endif
