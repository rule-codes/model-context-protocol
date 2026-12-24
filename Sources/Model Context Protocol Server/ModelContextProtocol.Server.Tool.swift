import IETF_RFC_8259
public import JSON
public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Server {
    @frozen public struct Tool {
        public var definition: ModelContextProtocol.Tool
        public var answer: Answer

        public init(definition: ModelContextProtocol.Tool, answer: @escaping Answer) {
            self.definition = definition
            self.answer = answer
        }
    }
}

extension ModelContextProtocol.Server.Tool {
    public typealias Answer =
        @Sendable (_ arguments: JSON, _ context: ModelContextProtocol.Server.Context) async throws(JSON_RPC::JSONRPC.Error)
        -> ModelContextProtocol.Tool.Call.Result
}

extension ModelContextProtocol.Server.Tool {
    public init(
        definition: ModelContextProtocol.Tool,
        call: @escaping @Sendable (JSON) async -> ModelContextProtocol.Tool.Call.Result
    ) {
        self.init(definition: definition, answer: { arguments, _ in await call(arguments) })
    }

    public var call: @Sendable (JSON) async -> ModelContextProtocol.Tool.Call.Result {
        get {
            let answer = answer
            return { arguments in
                do throws(JSON_RPC::JSONRPC.Error) {
                    return try await answer(arguments, ModelContextProtocol.Server.Context(withoutClientIn: .`2025-11-25`))
                } catch {
                    return .failure(error.message)
                }
            }
        }
        set { answer = { arguments, _ in await newValue(arguments) } }
    }
}

extension ModelContextProtocol.Server.Tool {
    public init(
        name: String,
        description: String,
        input: JSON,
        environment: Environment,
        call: @escaping @Sendable (JSON) async -> ModelContextProtocol.Tool.Call.Result
    ) {
        self.init(
            definition: ModelContextProtocol.Tool(
                name: name,
                description: description,
                inputSchema: IETF.RFC.`8259`.Value(input),
                annotations: environment.annotations
            ),
            call: call
        )
    }
}

extension ModelContextProtocol.Server.Tool {
    public init(
        name: String,
        description: String,
        parameters: [ModelContextProtocol.Server.Parameter],
        annotations: ModelContextProtocol.Tool.Annotations = ModelContextProtocol.Tool.Annotations(),
        call: @escaping @Sendable (JSON) async -> ModelContextProtocol.Tool.Call.Result
    ) {
        self.init(
            definition: ModelContextProtocol.Tool(
                name: name,
                description: description,
                inputSchema: IETF.RFC.`8259`.Value(parameters.schema),
                annotations: annotations
            ),
            call: call
        )
    }
}
