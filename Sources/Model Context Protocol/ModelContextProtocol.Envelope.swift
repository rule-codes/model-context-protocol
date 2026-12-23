internal import IETF_RFC_8259
internal import JSON_RPC

extension ModelContextProtocol {
    enum Envelope {}
}

extension ModelContextProtocol.Envelope {
    static var invalid: JSON_RPC::JSONRPC.Error {
        JSON_RPC::JSONRPC.Error(code: .invalidRequest, message: "Invalid Request")
    }

    static func missing(_ what: String) -> JSON_RPC::JSONRPC.Error {
        JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "missing \(what)")
    }

    static func require(
        _ method: ModelContextProtocol.Method,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard method.revisions?.contains(version) == true else {
            throw JSON_RPC::JSONRPC.Error(code: .methodNotFound, message: "Method not found")
        }
    }

    static func parameters<T: ModelContextProtocol.Message>(
        of message: T,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> JSON_RPC::JSONRPC.Parameters? {
        try require(T.method, in: version)
        guard let object = try message.value(in: version).object else { throw invalid }
        return object.isEmpty ? nil : .byName(object)
    }

    static func message<T: ModelContextProtocol.Message>(
        of request: JSON_RPC::JSONRPC.Request,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> T {
        guard request.method == T.method.rawValue else { throw invalid }
        try require(T.method, in: version)
        switch request.params {
        case .none: return try T(.object(IETF.RFC.`8259`.Object()), in: version)
        case .byName(let object): return try T(.object(object), in: version)
        case .byPosition: throw invalid
        }
    }
}
