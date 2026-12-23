public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Tool {
    @frozen public struct Annotations: ModelContextProtocol.Representable {
        public var title: String?
        public var readOnlyHint: Bool?
        public var destructiveHint: Bool?
        public var idempotentHint: Bool?
        public var openWorldHint: Bool?
        public var other: IETF.RFC.`8259`.Object

        public init(
            title: String? = nil,
            readOnlyHint: Bool? = nil,
            destructiveHint: Bool? = nil,
            idempotentHint: Bool? = nil,
            openWorldHint: Bool? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.title = title
            self.readOnlyHint = readOnlyHint
            self.destructiveHint = destructiveHint
            self.idempotentHint = idempotentHint
            self.openWorldHint = openWorldHint
            self.other = other
        }
    }
}

extension ModelContextProtocol.Tool.Annotations {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-03-26`, "a tool annotation")
        self.init()
        title = try reader.string(ifPresent: "title")
        readOnlyHint = try reader.bool(ifPresent: "readOnlyHint")
        destructiveHint = try reader.bool(ifPresent: "destructiveHint")
        idempotentHint = try reader.bool(ifPresent: "idempotentHint")
        openWorldHint = try reader.bool(ifPresent: "openWorldHint")
        other = reader.other
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("title", title)
        writer.bool("readOnlyHint", readOnlyHint)
        writer.bool("destructiveHint", destructiveHint)
        writer.bool("idempotentHint", idempotentHint)
        writer.bool("openWorldHint", openWorldHint)
        return writer.value(keeping: other)
    }
}
