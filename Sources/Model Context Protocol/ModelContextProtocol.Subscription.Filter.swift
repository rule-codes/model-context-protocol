public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Subscription {
    @frozen public struct Filter: ModelContextProtocol.Representable {
        public var toolsListChanged: Bool?
        public var promptsListChanged: Bool?
        public var resourcesListChanged: Bool?
        public var resourceSubscriptions: [String]?
        public var other: IETF.RFC.`8259`.Object

        public init(
            toolsListChanged: Bool? = nil,
            promptsListChanged: Bool? = nil,
            resourcesListChanged: Bool? = nil,
            resourceSubscriptions: [String]? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.toolsListChanged = toolsListChanged
            self.promptsListChanged = promptsListChanged
            self.resourcesListChanged = resourcesListChanged
            self.resourceSubscriptions = resourceSubscriptions
            self.other = other
        }
    }
}

extension ModelContextProtocol.Subscription.Filter {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2026-07-28`, "Filter")
        let toolsListChanged: Bool? = try reader.bool(ifPresent: "toolsListChanged")
        let promptsListChanged: Bool? = try reader.bool(ifPresent: "promptsListChanged")
        let resourcesListChanged: Bool? = try reader.bool(ifPresent: "resourcesListChanged")
        let resourceSubscriptions: [String]? = try reader.strings(ifPresent: "resourceSubscriptions")
        self.init(
            toolsListChanged: toolsListChanged,
            promptsListChanged: promptsListChanged,
            resourcesListChanged: resourcesListChanged,
            resourceSubscriptions: resourceSubscriptions,
            other: reader.other
        )
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2026-07-28`, "Filter")
        writer.bool("toolsListChanged", toolsListChanged)
        writer.bool("promptsListChanged", promptsListChanged)
        writer.bool("resourcesListChanged", resourcesListChanged)
        writer.strings("resourceSubscriptions", resourceSubscriptions)
        return writer.value(keeping: other)
    }
}
