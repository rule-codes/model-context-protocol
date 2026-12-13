public import IETF_RFC_8259

extension ModelContextProtocol {
    @frozen public struct Implementation: Sendable, Hashable {
        public var name: String
        // swift-linter:disable:next raw concept
        // REASON: MCP's Implementation.version is any string the implementer chooses, and the protocol doesn't constrain it to Version.Semantic or Version.Tools
        public var version: String
        public var title: String?

        // swift-linter:disable:next raw concept
        // REASON: MCP's Implementation.version is any string the implementer chooses, and the protocol doesn't constrain it to Version.Semantic or Version.Tools
        public init(name: String, version: String, title: String? = nil) {
            self.name = name
            self.version = version
            self.title = title
        }
    }
}

extension ModelContextProtocol.Implementation {
    public var value: IETF.RFC.`8259`.Value {
        var members: [(key: String, value: IETF.RFC.`8259`.Value)] = []
        members.reserveCapacity(3)
        members.append(("name", .string(name)))
        members.append(("version", .string(version)))
        if let title { members.append(("title", .string(title))) }
        return .object(IETF.RFC.`8259`.Object(members))
    }
}
