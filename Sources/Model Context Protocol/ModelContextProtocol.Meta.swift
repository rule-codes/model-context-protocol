public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Meta: ModelContextProtocol.Representable {
        public var progressToken: ModelContextProtocol.Progress.Token?
        public var protocolVersion: ModelContextProtocol.Version?
        public var clientInfo: ModelContextProtocol.Implementation?
        public var clientCapabilities: ModelContextProtocol.Capabilities.Client?
        public var logLevel: ModelContextProtocol.Logging.Level?
        public var serverInfo: ModelContextProtocol.Implementation?
        public var subscriptionID: JSON_RPC::JSONRPC.ID?
        public var relatedTaskID: String?
        public var other: IETF.RFC.`8259`.Object

        public init(
            progressToken: ModelContextProtocol.Progress.Token? = nil,
            protocolVersion: ModelContextProtocol.Version? = nil,
            clientInfo: ModelContextProtocol.Implementation? = nil,
            clientCapabilities: ModelContextProtocol.Capabilities.Client? = nil,
            logLevel: ModelContextProtocol.Logging.Level? = nil,
            serverInfo: ModelContextProtocol.Implementation? = nil,
            subscriptionID: JSON_RPC::JSONRPC.ID? = nil,
            relatedTaskID: String? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.progressToken = progressToken
            self.protocolVersion = protocolVersion
            self.clientInfo = clientInfo
            self.clientCapabilities = clientCapabilities
            self.logLevel = logLevel
            self.serverInfo = serverInfo
            self.subscriptionID = subscriptionID
            self.relatedTaskID = relatedTaskID
            self.other = other
        }
    }
}

extension ModelContextProtocol.Meta {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        self.init()
        progressToken = try reader.node(ifPresent: "progressToken")
        if !version.initializes {
            protocolVersion = try reader.string(ifPresent: Key.protocolVersion).map(ModelContextProtocol.Version.init(rawValue:))
            clientInfo = try reader.node(ifPresent: Key.clientInfo)
            clientCapabilities = try reader.node(ifPresent: Key.clientCapabilities)
            logLevel = try reader.node(ifPresent: Key.logLevel)
            serverInfo = try reader.node(ifPresent: Key.serverInfo)
            subscriptionID = try reader.optional(Key.subscriptionID) { JSON_RPC::JSONRPC.ID($0) }
        }
        if version == .`2025-11-25`, let task = try reader.object(ifPresent: Key.relatedTask) {
            guard let id = task["taskId"]?.string else { throw ModelContextProtocol.Reader.invalid("missing taskId") }
            relatedTaskID = id
        }
        other = reader.other
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("progressToken", progressToken)
        if !version.initializes {
            try writer.node(Key.protocolVersion, protocolVersion)
            try writer.node(Key.clientInfo, clientInfo)
            try writer.node(Key.clientCapabilities, clientCapabilities)
            try writer.node(Key.logLevel, logLevel)
            try writer.node(Key.serverInfo, serverInfo)
            writer.put(Key.subscriptionID, subscriptionID?.value)
        }
        if version == .`2025-11-25`, let relatedTaskID {
            writer.object(Key.relatedTask, IETF.RFC.`8259`.Object([("taskId", .string(relatedTaskID))]))
        }
        return writer.value(keeping: other)
    }
}
