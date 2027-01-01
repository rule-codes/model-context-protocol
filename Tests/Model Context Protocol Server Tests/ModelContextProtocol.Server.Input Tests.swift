import JSON
import Model_Context_Protocol_Server
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `ModelContextProtocol.Server.Input Tests` {

    enum Mode: String, CaseIterable, Sendable, JSON.Coded {
        case fast
        case thorough
    }

    enum Echo {
        struct Input: ModelContextProtocol.Server.Input {
            let text: String
            let mode: Mode

            static var parameters: [ModelContextProtocol.Server.Parameter] {
                [
                    .init(name: "text", schema: .string, description: "Text to echo"),
                    .init(name: "mode", schema: .choice(of: Mode.self), isRequired: false),
                ]
            }

            struct Coder: JSON.Coding {
                typealias Input = JSON.Span.Stream
                typealias Output = Echo.Input
                typealias Failure = JSON.Error

                let object = JSON.Object(
                    JSON.Member("text", JSON.String()),
                    JSON.Member("mode", Mode.coder, absent: .fast)
                )

                var shape: JSON.Shape { object.shape }

                func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Echo.Input {
                    let output = try object.parse(&input)
                    return Echo.Input(text: output.0, mode: output.1)
                }

                func serialize(_ output: borrowing Echo.Input, into buffer: inout Buffer) throws(JSON.Error) {
                    try object.serialize((output.text, output.mode), into: &buffer)
                }
            }

            static var coder: Coder { Coder() }
        }

        struct Output: JSON.Coded, Sendable {
            let echoed: String

            struct Coder: JSON.Coding {
                typealias Input = JSON.Span.Stream
                typealias Output = Echo.Output
                typealias Failure = JSON.Error

                let object = JSON.Object(JSON.Member("echoed", JSON.String()))

                var shape: JSON.Shape { object.shape }

                func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Echo.Output {
                    Echo.Output(echoed: try object.parse(&input))
                }

                func serialize(_ output: borrowing Echo.Output, into buffer: inout Buffer) throws(JSON.Error) {
                    try object.serialize(output.echoed, into: &buffer)
                }
            }

            static var coder: Coder { Coder() }
        }

        enum Failure: Swift.Error {
            case rejected
        }
    }

    @Test
    func `typed tool derives schema and decodes input and encodes output`() async throws {
        let tool = ModelContextProtocol.Server.Tool(
            name: "typed_echo",
            description: "Echoes with mode.",
            input: Echo.Input.self,
            environment: .unmodified
        ) { input throws(Echo.Failure) -> Echo.Output in
            if input.text.isEmpty { throw .rejected }
            return Echo.Output(echoed: "\(input.mode.rawValue):\(input.text)")
        }

        let server = ModelContextProtocol.Server(
            name: "typed-test",
            version: "1.0.0",
            instructions: "",
            tools: [tool]
        )

        let listRaw = try #require(await server.respond(to: #"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#))
        let list = try JSON.parse(listRaw)
        let schema = list.result.tools[0].inputSchema
        #expect(String(schema.type) == "object")
        #expect(String(schema.properties.text.type) == "string")
        #expect(schema.properties.mode.enum.array?.map(String.init) == ["fast", "thorough"])

        let okRaw = try #require(
            await server.respond(
                to: #"{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"typed_echo","arguments":{"text":"hi","mode":"thorough"}}}"#
            )
        )
        let ok = try JSON.parse(okRaw)
        #expect(Bool(ok.result.isError) == false)
        #expect(String(ok.result.structuredContent.echoed) == "thorough:hi")

        let badRaw = try #require(
            await server.respond(
                to: #"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"typed_echo","arguments":{}}}"#
            )
        )
        let bad = try JSON.parse(badRaw)
        #expect(Bool(bad.result.isError) == true)
    }
}

extension `ModelContextProtocol.Server.Input Tests` {
    @Test
    func `a tool of no input lists an object and takes a call, answering an empty object`() async throws {
        let tool = ModelContextProtocol.Server.Tool(
            name: "ping",
            description: "Pings.",
            input: ModelContextProtocol.Server.Empty.self,
            environment: .unmodified
        ) { (_: ModelContextProtocol.Server.Empty) async throws(Never) -> ModelContextProtocol.Server.Empty in
            ModelContextProtocol.Server.Empty()
        }
        let server = ModelContextProtocol.Server(name: "empty-test", version: "1.0.0", instructions: "", tools: [tool])

        let listRaw = try #require(await server.respond(to: #"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#))
        #expect(String(try JSON.parse(listRaw).result.tools[0].inputSchema.type) == "object")

        let calledRaw = try #require(
            await server.respond(to: #"{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"ping","arguments":{}}}"#)
        )
        let called = try JSON.parse(calledRaw)
        #expect(Bool(called.result.isError) == false)
        #expect(calledRaw.contains(#""structuredContent":{}"#))
        #expect(ModelContextProtocol.Server.Empty.coder.shape == .object([]))
    }
}
