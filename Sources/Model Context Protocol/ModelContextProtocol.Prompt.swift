public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Prompt: ModelContextProtocol.Representable {
        public var name: String
        public var title: String?
        public var description: String?
        public var arguments: [ModelContextProtocol.Prompt.Argument]?
        public var icons: [ModelContextProtocol.Icon]?
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            name: String,
            title: String? = nil,
            description: String? = nil,
            arguments: [ModelContextProtocol.Prompt.Argument]? = nil,
            icons: [ModelContextProtocol.Icon]? = nil,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.name = name
            self.title = title
            self.description = description
            self.arguments = arguments
            self.icons = icons
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Prompt {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let name: String = try reader.string("name")
        let title: String? = version >= .`2025-06-18` ? try reader.string(ifPresent: "title") : nil
        let description: String? = try reader.string(ifPresent: "description")
        let arguments: [ModelContextProtocol.Prompt.Argument]? = try reader.nodes(ifPresent: "arguments")
        let icons: [ModelContextProtocol.Icon]? = version >= .`2025-11-25` ? try reader.nodes(ifPresent: "icons") : nil
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(name: name, title: title, description: description, arguments: arguments, icons: icons, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("name", name)
        if version >= .`2025-06-18` { writer.string("title", title) }
        writer.string("description", description)
        try writer.nodes("arguments", arguments)
        if version >= .`2025-11-25` { try writer.nodes("icons", icons) }
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
