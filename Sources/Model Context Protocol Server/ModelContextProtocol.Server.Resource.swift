public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Server {
    @frozen public struct Resource: Sendable {
        public var definition: ModelContextProtocol.Resource
        public var read: @Sendable (Context) async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Resource.Read.Result

        public init(
            definition: ModelContextProtocol.Resource,
            read: @escaping @Sendable (Context) async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Resource.Read.Result
        ) {
            self.definition = definition
            self.read = read
        }
    }
}

extension ModelContextProtocol.Server.Resource {
    public init(
        definition: ModelContextProtocol.Resource,
        text: @escaping @Sendable (ModelContextProtocol.Server.Context) async throws(JSON_RPC::JSONRPC.Error) -> String
    ) {
        self.init(definition: definition) { context throws(JSON_RPC::JSONRPC.Error) in
            let body = ModelContextProtocol.Resource.Contents.Body.text(try await text(context))
            return ModelContextProtocol.Resource.Read.Result(
                contents: [
                    ModelContextProtocol.Resource.Contents(uri: definition.uri, mimeType: definition.mimeType, body: body)
                ]
            )
        }
    }
}
