public import IETF_RFC_3986
public import IETF_RFC_8259
public import JSON_RPC
import Product_Macro

extension ModelContextProtocol {
    @Memberwise
    @frozen public struct Implementation: ModelContextProtocol.Representable {
        public var name: String
        public var version: ModelContextProtocol.Implementation.Version
        public var title: String?
        public var description: String?
        public var websiteURL: IETF.RFC.`3986`.URI?
        public var icons: [ModelContextProtocol.Icon]?
        public var other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
    }
}

extension ModelContextProtocol.Implementation {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in revision: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: revision)
        let name = try reader.string("name")
        let version = ModelContextProtocol.Implementation.Version(try reader.string("version"))
        self.init(name: name, version: version)
        if revision >= .`2025-06-18` { title = try reader.string(ifPresent: "title") }
        if revision >= .`2025-11-25` {
            description = try reader.string(ifPresent: "description")
            websiteURL = try reader.uri(ifPresent: "websiteUrl")
            icons = try reader.nodes(ifPresent: "icons")
        }
        other = reader.other
    }

    public func value(
        in revision: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: revision)
        writer.string("name", name)
        writer.string("version", version.text)
        if revision >= .`2025-06-18` { writer.string("title", title) }
        if revision >= .`2025-11-25` {
            writer.string("description", description)
            writer.string("websiteUrl", websiteURL?.value)
            try writer.nodes("icons", icons)
        }
        return writer.value(keeping: other)
    }
}
