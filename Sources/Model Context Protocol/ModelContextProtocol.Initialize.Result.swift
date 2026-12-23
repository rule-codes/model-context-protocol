public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Initialize {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var protocolVersion: ModelContextProtocol.Version
        public var capabilities: ModelContextProtocol.Capabilities.Server
        public var serverInfo: ModelContextProtocol.Implementation
        public var instructions: String?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            protocolVersion: ModelContextProtocol.Version,
            capabilities: ModelContextProtocol.Capabilities.Server,
            serverInfo: ModelContextProtocol.Implementation,
            instructions: String? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.protocolVersion = protocolVersion
            self.capabilities = capabilities
            self.serverInfo = serverInfo
            self.instructions = instructions
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Initialize.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let protocolVersion: ModelContextProtocol.Version = try reader.node("protocolVersion")
        let capabilities: ModelContextProtocol.Capabilities.Server = try reader.node("capabilities")
        let serverInfo: ModelContextProtocol.Implementation = try reader.node("serverInfo")
        let instructions: String? = try reader.string(ifPresent: "instructions")
        self.init(protocolVersion: protocolVersion, capabilities: capabilities, serverInfo: serverInfo, instructions: instructions, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.result(meta)
        try writer.node("protocolVersion", protocolVersion)
        try writer.node("capabilities", capabilities)
        try writer.node("serverInfo", serverInfo)
        writer.string("instructions", instructions)
        return writer.value(keeping: other)
    }
}
