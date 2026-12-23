public import JSON_RPC

extension ModelContextProtocol {
    public protocol Notification: ModelContextProtocol.Message {}
}

extension ModelContextProtocol.Notification {
    public func notification(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> JSON_RPC::JSONRPC.Request {
        JSON_RPC::JSONRPC.Request(
            method: Self.method.rawValue,
            params: try ModelContextProtocol.Envelope.parameters(of: self, in: version),
            id: nil
        )
    }

    public init(
        _ request: JSON_RPC::JSONRPC.Request,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard request.isNotification else { throw ModelContextProtocol.Envelope.invalid }
        self = try ModelContextProtocol.Envelope.message(of: request, in: version)
    }
}
