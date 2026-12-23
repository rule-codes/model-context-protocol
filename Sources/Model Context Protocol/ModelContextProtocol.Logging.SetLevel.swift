public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Logging {
    @frozen public struct SetLevel: ModelContextProtocol.Request {
        public var level: ModelContextProtocol.Logging.Level
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            level: ModelContextProtocol.Logging.Level,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.level = level
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Logging.SetLevel {
    public typealias Answer = ModelContextProtocol.Empty

    public static let method = ModelContextProtocol.Method.loggingSetLevel
}

extension ModelContextProtocol.Logging.SetLevel {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let level: ModelContextProtocol.Logging.Level = try reader.required("level") { $0.string.flatMap(ModelContextProtocol.Logging.Level.init(rawValue:)) }
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(level: level, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("level", level)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
