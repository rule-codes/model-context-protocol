public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Prompt {
    @frozen public struct Argument: ModelContextProtocol.Representable {
        public var name: String
        public var title: String?
        public var description: String?
        public var isRequired: Bool?
        public var other: IETF.RFC.`8259`.Object

        public init(
            name: String,
            title: String? = nil,
            description: String? = nil,
            isRequired: Bool? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.name = name
            self.title = title
            self.description = description
            self.isRequired = isRequired
            self.other = other
        }
    }
}

extension ModelContextProtocol.Prompt.Argument {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let name: String = try reader.string("name")
        let title: String? = version >= .`2025-06-18` ? try reader.string(ifPresent: "title") : nil
        let description: String? = try reader.string(ifPresent: "description")
        let isRequired: Bool? = try reader.bool(ifPresent: "required")
        self.init(name: name, title: title, description: description, isRequired: isRequired, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("name", name)
        if version >= .`2025-06-18` { writer.string("title", title) }
        writer.string("description", description)
        writer.bool("required", isRequired)
        return writer.value(keeping: other)
    }
}
