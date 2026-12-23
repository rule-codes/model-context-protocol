public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Task {
    @frozen public struct Metadata: ModelContextProtocol.Representable {
        public var milliseconds: Int?
        public var other: IETF.RFC.`8259`.Object

        public init(
            milliseconds: Int? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.milliseconds = milliseconds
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
        let milliseconds: Int? = try reader.int(ifPresent: "ttl")
        self.init(milliseconds: milliseconds, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(only: .`2025-11-25`, "Metadata")
        writer.int("ttl", milliseconds)
        return writer.value(keeping: other)
    }
}
