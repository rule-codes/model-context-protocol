import IETF_RFC_8259
public import JSON
public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Server {
    public protocol Input: JSON.Coded, Sendable {
        static var parameters: [ModelContextProtocol.Server.Parameter] { get }
    }
}

extension ModelContextProtocol.Server.Schema {
    public static func choice<E: CaseIterable & RawRepresentable>(
        of _: E.Type
    ) -> Self where E.RawValue == String {
        .choice(E.allCases.map(\.rawValue))
    }
}

extension ModelContextProtocol.Server.Tool {
    public init<Input: ModelContextProtocol.Server.Input>(
        name: String,
        description: String,
        input _: Input.Type = Input.self,
        environment: Environment,
        call: @escaping @Sendable (Input) async -> ModelContextProtocol.Tool.Call.Result
    ) {
        self.init(
            name: name,
            description: description,
            input: Input.self,
            environment: environment,
            answer: { decoded, _ in await call(decoded) }
        )
    }

    public init<Input: ModelContextProtocol.Server.Input>(
        name: String,
        description: String,
        input _: Input.Type = Input.self,
        environment: Environment,
        execution: ModelContextProtocol.Tool.Execution? = nil,
        answer:
            @escaping @Sendable (Input, ModelContextProtocol.Server.Context) async throws(JSON_RPC::JSONRPC.Error)
            -> ModelContextProtocol.Tool.Call.Result
    ) {
        self.init(
            definition: ModelContextProtocol.Tool(
                name: name,
                description: description,
                inputSchema: IETF.RFC.`8259`.Value(Input.parameters.schema),
                annotations: environment.annotations,
                execution: execution
            ),
            answer: { arguments, context throws(JSON_RPC::JSONRPC.Error) in
                let decoded: Input
                do throws(JSON.Error) {
                    decoded = try Input.coder.parse(arguments.serialize())
                } catch {
                    return .failure("invalid arguments: \(error)")
                }
                return try await answer(decoded, context)
            }
        )
    }

    public init<Input: ModelContextProtocol.Server.Input, Output: JSON.Coded, Failure: Swift.Error>(
        name: String,
        description: String,
        input _: Input.Type = Input.self,
        environment: Environment,
        layout: JSON.Layout = .compacted,
        call: @escaping @Sendable (Input) async throws(Failure) -> Output
    ) {
        self.init(
            name: name,
            description: description,
            input: Input.self,
            environment: environment
        ) { (decoded: Input) in
            do throws(Failure) {
                let output = try await call(decoded)
                var bytes: [UInt8] = []
                do throws(JSON.Error) {
                    try Output.coder.serialize(output, into: &bytes)
                    return ModelContextProtocol.Tool.Call.Result(
                        value: try JSON.parse(String(decoding: bytes, as: UTF8.self)),
                        layout: layout
                    )
                } catch {
                    return .failure("invalid output: \(error)")
                }
            } catch {
                return .failure("\(error)")
            }
        }
    }
}
