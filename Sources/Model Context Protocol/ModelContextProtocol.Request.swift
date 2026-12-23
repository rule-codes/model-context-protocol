public import JSON_RPC

extension ModelContextProtocol {
    public protocol Request: ModelContextProtocol.Message {
        associatedtype Answer: ModelContextProtocol.Representable
    }
}

extension ModelContextProtocol.Request {
    public func request(
        id: JSON_RPC::JSONRPC.ID,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> JSON_RPC::JSONRPC.Request {
        guard id != .null else { throw ModelContextProtocol.Envelope.invalid }
        var message = self
        if !version.initializes {
            var meta = message.meta ?? ModelContextProtocol.Meta()
            guard meta.clientCapabilities != nil else {
                throw ModelContextProtocol.Envelope.missing("client capabilities")
            }
            meta.protocolVersion = version
            message.meta = meta
        }
        return JSON_RPC::JSONRPC.Request(
            method: Self.method.rawValue,
            params: try ModelContextProtocol.Envelope.parameters(of: message, in: version),
            id: id
        )
    }

    public init(
        _ request: JSON_RPC::JSONRPC.Request,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let id = request.id, id != .null else { throw ModelContextProtocol.Envelope.invalid }
        self = try ModelContextProtocol.Envelope.message(of: request, in: version)
        if !version.initializes {
            guard meta?.protocolVersion == version, meta?.clientCapabilities != nil else {
                throw ModelContextProtocol.Envelope.missing("protocol version or client capabilities")
            }
        }
    }

    public static func response(
        _ answer: Answer,
        id: JSON_RPC::JSONRPC.ID,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> JSON_RPC::JSONRPC.Response {
        try ModelContextProtocol.Envelope.require(Self.method, in: version)
        return JSON_RPC::JSONRPC.Response(id: id, result: .success(try answer.value(in: version)))
    }

    public static func answer(
        of response: JSON_RPC::JSONRPC.Response,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> Answer {
        try ModelContextProtocol.Envelope.require(Self.method, in: version)
        switch response.result {
        case .success(let value): return try Answer(value, in: version)
        case .failure(let error): throw error
        }
    }
}
