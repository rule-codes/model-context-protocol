public import IETF_RFC_3339
public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Annotations: ModelContextProtocol.Representable {
        public var audience: [ModelContextProtocol.Role]?
        public var priority: Double?
        public var lastModified: IETF.RFC.`3339`.DateTime?
        public var other: IETF.RFC.`8259`.Object

        public init(
            audience: [ModelContextProtocol.Role]? = nil,
            priority: Double? = nil,
            lastModified: IETF.RFC.`3339`.DateTime? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.audience = audience
            self.priority = priority
            self.lastModified = lastModified
            self.other = other
        }
    }
}

extension ModelContextProtocol.Annotations {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        self.init()
        if let names = try reader.strings(ifPresent: "audience") {
            let roles = names.compactMap(ModelContextProtocol.Role.init(rawValue:))
            guard roles.count == names.count else { throw ModelContextProtocol.Reader.invalid("invalid audience") }
            audience = roles
        }
        priority = try reader.double(ifPresent: "priority")
        if version >= .`2025-06-18` { lastModified = try reader.dateTime(ifPresent: "lastModified") }
        other = reader.other
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.strings("audience", audience?.map(\.rawValue))
        writer.double("priority", priority)
        if version >= .`2025-06-18` { writer.string("lastModified", lastModified?.description) }
        return writer.value(keeping: other)
    }
}
