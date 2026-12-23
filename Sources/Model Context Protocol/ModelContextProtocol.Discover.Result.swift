public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Discover {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var supportedVersions: [ModelContextProtocol.Version]
        public var capabilities: ModelContextProtocol.Capabilities.Server
        public var instructions: String?
        public var cache: ModelContextProtocol.Cache
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            supportedVersions: [ModelContextProtocol.Version],
            capabilities: ModelContextProtocol.Capabilities.Server,
            instructions: String? = nil,
            cache: ModelContextProtocol.Cache = ModelContextProtocol.Cache(),
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.supportedVersions = supportedVersions
            self.capabilities = capabilities
            self.instructions = instructions
            self.cache = cache
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Discover.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2026-07-28`, "Result")
        let meta = try reader.result()
        let supportedVersions: [ModelContextProtocol.Version] = try reader.nodes("supportedVersions")
        let capabilities: ModelContextProtocol.Capabilities.Server = try reader.node("capabilities")
        let instructions: String? = try reader.string(ifPresent: "instructions")
        let cache = try reader.cache()
        self.init(supportedVersions: supportedVersions, capabilities: capabilities, instructions: instructions, cache: cache, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2026-07-28`, "Result")
        try writer.result(meta)
        try writer.nodes("supportedVersions", supportedVersions)
        try writer.node("capabilities", capabilities)
        writer.string("instructions", instructions)
        writer.cache(cache)
        return writer.value(keeping: other)
    }
}
