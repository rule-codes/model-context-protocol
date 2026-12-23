public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Initialize: ModelContextProtocol.Request {
        public var protocolVersion: ModelContextProtocol.Version
        public var capabilities: ModelContextProtocol.Capabilities.Client
        public var clientInfo: ModelContextProtocol.Implementation
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            protocolVersion: ModelContextProtocol.Version,
            capabilities: ModelContextProtocol.Capabilities.Client,
            clientInfo: ModelContextProtocol.Implementation,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.protocolVersion = protocolVersion
            self.capabilities = capabilities
            self.clientInfo = clientInfo
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Initialize {
    public typealias Answer = ModelContextProtocol.Initialize.Result

    public static let method = ModelContextProtocol.Method.initialize
}

extension ModelContextProtocol.Initialize {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let protocolVersion: ModelContextProtocol.Version = try reader.node("protocolVersion")
        let capabilities: ModelContextProtocol.Capabilities.Client = try reader.node("capabilities")
        let clientInfo: ModelContextProtocol.Implementation = try reader.node("clientInfo")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(protocolVersion: protocolVersion, capabilities: capabilities, clientInfo: clientInfo, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("protocolVersion", protocolVersion)
        try writer.node("capabilities", capabilities)
        try writer.node("clientInfo", clientInfo)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
