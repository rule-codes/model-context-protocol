import IETF_RFC_8259
public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    // UNFROZEN: a handshake will settle more as the protocol grows.
    public struct Agreement: Hashable, Sendable {
        public let version: ModelContextProtocol.Version
        public let capabilities: ModelContextProtocol.Capabilities.Server
        public let info: ModelContextProtocol.Implementation?
        public let instructions: ModelContextProtocol.Client.Claim?

        public init(
            version: ModelContextProtocol.Version,
            capabilities: ModelContextProtocol.Capabilities.Server,
            info: ModelContextProtocol.Implementation? = nil,
            instructions: ModelContextProtocol.Client.Claim? = nil
        ) {
            self.version = version
            self.capabilities = capabilities
            self.info = info
            self.instructions = instructions
        }
    }
}

extension ModelContextProtocol.Client.Agreement {
    public func offers(_ method: ModelContextProtocol.Method) -> Bool {
        switch method {
        case .toolsList, .toolsCall: capabilities.tools != nil
        case .resourcesList, .resourceTemplatesList, .resourcesRead: capabilities.resources != nil
        case .resourcesSubscribe, .resourcesUnsubscribe: capabilities.resources?.subscribe == true
        case .promptsList, .promptsGet: capabilities.prompts != nil
        case .completionComplete: capabilities.completions != nil || version < .`2025-03-26`
        case .loggingSetLevel: capabilities.logging != nil
        case .tasksGet, .tasksResult, .tasksList, .tasksCancel: capabilities.tasks != nil
        default: true
        }
    }
}
