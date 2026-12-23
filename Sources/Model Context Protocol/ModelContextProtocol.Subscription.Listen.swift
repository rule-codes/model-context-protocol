public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Subscription {
    @frozen public struct Listen: ModelContextProtocol.Request {
        public var notifications: ModelContextProtocol.Subscription.Filter
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            notifications: ModelContextProtocol.Subscription.Filter,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.notifications = notifications
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Subscription.Listen {
    public typealias Answer = ModelContextProtocol.Empty

    public static let method = ModelContextProtocol.Method.subscriptionsListen
}

extension ModelContextProtocol.Subscription.Listen {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let notifications: ModelContextProtocol.Subscription.Filter = try reader.node("notifications")
        let meta: ModelContextProtocol.Meta? = try reader.node(ifPresent: "_meta")
        self.init(notifications: notifications, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("notifications", notifications)
        try writer.node("_meta", meta)
        return writer.value(keeping: other)
    }
}
