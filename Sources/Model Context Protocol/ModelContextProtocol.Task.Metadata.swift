public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Task {
    @frozen public struct Metadata: ModelContextProtocol.Representable {
        public var timeToLive: Duration?
        public var other: IETF.RFC.`8259`.Object

        public init(
            timeToLive: Duration? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.timeToLive = timeToLive
            self.other = other
        }
    }
}

extension ModelContextProtocol.Task.Metadata {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(only: .`2025-11-25`, "Metadata")
        let timeToLive = try reader.duration(ifPresent: "ttl")
        self.init(timeToLive: timeToLive, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(only: .`2025-11-25`, "Metadata")
        writer.duration("ttl", timeToLive)
        return writer.value(keeping: other)
    }
}
