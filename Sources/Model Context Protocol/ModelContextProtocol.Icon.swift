public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Icon: ModelContextProtocol.Representable {
        public var source: String
        public var mimeType: String?
        public var sizes: [String]?
        public var theme: ModelContextProtocol.Icon.Theme?
        public var other: IETF.RFC.`8259`.Object

        public init(
            source: String,
            mimeType: String? = nil,
            sizes: [String]? = nil,
            theme: ModelContextProtocol.Icon.Theme? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.source = source
            self.mimeType = mimeType
            self.sizes = sizes
            self.theme = theme
            self.other = other
        }
    }
}

extension ModelContextProtocol.Icon {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2025-11-25`, "an icon")
        let source = try reader.string("src")
        let mimeType = try reader.string(ifPresent: "mimeType")
        let sizes = try reader.strings(ifPresent: "sizes")
        let theme = try reader.optional("theme") { $0.string.flatMap(ModelContextProtocol.Icon.Theme.init(rawValue:)) }
        self.init(source: source, mimeType: mimeType, sizes: sizes, theme: theme, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("src", source)
        writer.string("mimeType", mimeType)
        writer.strings("sizes", sizes)
        writer.string("theme", theme?.rawValue)
        return writer.value(keeping: other)
    }
}
