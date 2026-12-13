public import IETF_RFC_8259

extension ModelContextProtocol.Initialize {
    @frozen public struct Result: Sendable, Hashable {
        public var protocolVersion: ModelContextProtocol.Version
        public var capabilities: ModelContextProtocol.Capabilities
        public var serverInfo: ModelContextProtocol.Implementation
        public var instructions: String?

        public init(
            protocolVersion: ModelContextProtocol.Version,
            capabilities: ModelContextProtocol.Capabilities,
            serverInfo: ModelContextProtocol.Implementation,
            instructions: String? = nil
        ) {
            self.protocolVersion = protocolVersion
            self.capabilities = capabilities
            self.serverInfo = serverInfo
            self.instructions = instructions
        }
    }
}

extension ModelContextProtocol.Initialize.Result {
    public var value: IETF.RFC.`8259`.Value {
        var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        members.reserveCapacity(4)
        members.append(("protocolVersion", protocolVersion.value))
        members.append(("capabilities", capabilities.value))
        members.append(("serverInfo", serverInfo.value))
        if let instructions { members.append(("instructions", .string(instructions))) }
        return .object(IETF.RFC.`8259`.Object(members))
    }
}
