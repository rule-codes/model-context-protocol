public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol {
    public enum Laws {}
}

extension ModelContextProtocol.Laws {
    public static func reads<T: ModelContextProtocol.Representable>(
        _ value: T,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> Bool {
        try T(value.value(in: version), in: version) == value
    }

    public static func keeps<T: ModelContextProtocol.Message>(
        _ meta: ModelContextProtocol.Meta,
        of message: T,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> Bool {
        var sent = message
        sent.meta = meta
        return try T(sent.value(in: version), in: version).meta == meta
    }

    public static func delivers<T: ModelContextProtocol.Notification>(
        _ notification: T,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> Bool {
        try T(notification.notification(in: version), in: version) == notification
    }

    public static func delivers<T: ModelContextProtocol.Request>(
        _ request: T,
        id: JSON_RPC::JSONRPC.ID,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> Bool {
        var expected = request
        if !version.initializes {
            var meta = expected.meta ?? ModelContextProtocol.Meta()
            meta.protocolVersion = version
            expected.meta = meta
        }
        return try T(request.request(id: id, in: version), in: version) == expected
    }
}
