public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Server {
    @frozen public struct Prompt: Sendable {
        public var definition: ModelContextProtocol.Prompt
        public var get: Get

        public init(definition: ModelContextProtocol.Prompt, get: @escaping Get) {
            self.definition = definition
            self.get = get
        }
    }
}

extension ModelContextProtocol.Server.Prompt {
    public typealias Get =
        @Sendable (_ arguments: [String: String], _ context: ModelContextProtocol.Server.Context) async throws(JSON_RPC::JSONRPC.Error)
        -> ModelContextProtocol.Prompt.Get.Result
}
