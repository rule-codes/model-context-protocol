public import Cardinal
public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Completion {
    @frozen public struct Values: ModelContextProtocol.Representable {
        public var values: [String]
        public var total: Cardinal?
        public var hasMore: Bool?
        public var other: IETF.RFC.`8259`.Object

        public init(
            values: [String],
            total: Cardinal? = nil,
            hasMore: Bool? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.values = values
            self.total = total
            self.hasMore = hasMore
            self.other = other
        }
    }
}

extension ModelContextProtocol.Completion.Values {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let values: [String] = try reader.strings("values")
        let total: Cardinal? = try reader.cardinal(ifPresent: "total")
        let hasMore: Bool? = try reader.bool(ifPresent: "hasMore")
        self.init(values: values, total: total, hasMore: hasMore, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.strings("values", values)
        writer.cardinal("total", total)
        writer.bool("hasMore", hasMore)
        return writer.value(keeping: other)
    }
}
