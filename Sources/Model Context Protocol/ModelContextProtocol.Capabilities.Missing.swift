public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Capabilities {
    @frozen public struct Missing: ModelContextProtocol.Representable {
        public var requiredCapabilities: ModelContextProtocol.Capabilities.Client
        public var other: IETF.RFC.`8259`.Object

        public init(
            requiredCapabilities: ModelContextProtocol.Capabilities.Client,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.requiredCapabilities = requiredCapabilities
            self.other = other
        }
    }
}

extension ModelContextProtocol.Capabilities.Missing {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2026-07-28`, "Missing")
        let requiredCapabilities: ModelContextProtocol.Capabilities.Client = try reader.node("requiredCapabilities")
        self.init(requiredCapabilities: requiredCapabilities, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2026-07-28`, "Missing")
        try writer.node("requiredCapabilities", requiredCapabilities)
        return writer.value(keeping: other)
    }
}
