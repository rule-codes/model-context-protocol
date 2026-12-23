public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Logging {
    @frozen public struct Message: ModelContextProtocol.Notification {
        public var level: ModelContextProtocol.Logging.Level
        public var logger: String?
        public var data: IETF.RFC.`8259`.Value
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            level: ModelContextProtocol.Logging.Level,
            logger: String? = nil,
            data: IETF.RFC.`8259`.Value,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.level = level
            self.logger = logger
            self.data = data
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Logging.Message {
    public static let method = ModelContextProtocol.Method.loggingMessage
}

extension ModelContextProtocol.Logging.Message {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let level: ModelContextProtocol.Logging.Level = try reader.required("level") { $0.string.flatMap(ModelContextProtocol.Logging.Level.init(rawValue:)) }
        let logger: String? = try reader.string(ifPresent: "logger")
        let data: IETF.RFC.`8259`.Value = try reader.required("data") { $0 }
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(level: level, logger: logger, data: data, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("level", level)
        writer.string("logger", logger)
        writer.put("data", data)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
