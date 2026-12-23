public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Implementation: ModelContextProtocol.Representable {
        public var name: String
        // swift-linter:disable:next raw concept
        // REASON: MCP's Implementation.version is any string the implementer chooses, and the protocol doesn't constrain it to Version.Semantic or Version.Tools
        public var version: String
        public var title: String?
        public var description: String?
        public var websiteURL: String?
        public var icons: [ModelContextProtocol.Icon]?
        public var other: IETF.RFC.`8259`.Object

        // swift-linter:disable:next raw concept
        // REASON: MCP's Implementation.version is any string the implementer chooses, and the protocol doesn't constrain it to Version.Semantic or Version.Tools
        public init(
            name: String,
            version: String,
            title: String? = nil,
            description: String? = nil,
            websiteURL: String? = nil,
            icons: [ModelContextProtocol.Icon]? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.name = name
            self.version = version
            self.title = title
            self.description = description
            self.websiteURL = websiteURL
            self.icons = icons
            self.other = other
        }
    }
}

extension ModelContextProtocol.Implementation {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in revision: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: revision)
        let name = try reader.string("name")
        let version = try reader.string("version")
        self.init(name: name, version: version)
        if revision >= .`2025-06-18` { title = try reader.string(ifPresent: "title") }
        if revision >= .`2025-11-25` {
            description = try reader.string(ifPresent: "description")
            websiteURL = try reader.string(ifPresent: "websiteUrl")
            icons = try reader.nodes(ifPresent: "icons")
        }
        other = reader.other
    }

    public func value(
        in revision: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: revision)
        writer.string("name", name)
        writer.string("version", version)
        if revision >= .`2025-06-18` { writer.string("title", title) }
        if revision >= .`2025-11-25` {
            writer.string("description", description)
            writer.string("websiteUrl", websiteURL)
            try writer.nodes("icons", icons)
        }
        return writer.value(keeping: other)
    }
}
