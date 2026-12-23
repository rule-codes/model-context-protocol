public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Version {
    @frozen public struct Unsupported: ModelContextProtocol.Representable {
        public var supported: [ModelContextProtocol.Version]
        public var requested: ModelContextProtocol.Version
        public var other: IETF.RFC.`8259`.Object

        public init(
            supported: [ModelContextProtocol.Version],
            requested: ModelContextProtocol.Version,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.supported = supported
            self.requested = requested
            self.other = other
        }
    }
}

extension ModelContextProtocol.Version.Unsupported {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2026-07-28`, "Unsupported")
        let supported: [ModelContextProtocol.Version] = try reader.nodes("supported")
        let requested: ModelContextProtocol.Version = try reader.node("requested")
        self.init(supported: supported, requested: requested, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2026-07-28`, "Unsupported")
        try writer.nodes("supported", supported)
        try writer.node("requested", requested)
        return writer.value(keeping: other)
    }
}
