internal import IETF_RFC_8259
internal import JSON_RPC

extension ModelContextProtocol.Reader {
    mutating func result() throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Meta? {
        if !version.initializes, let type = try string(ifPresent: "resultType"), type != "complete" {
            throw Self.invalid("result type is not complete")
        }
        return try node(ifPresent: "_meta")
    }

    mutating func cache() throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Cache {
        guard !version.initializes else { return ModelContextProtocol.Cache() }
        let timeToLive = max(try duration(ifPresent: "ttlMs") ?? .zero, .zero)
        let scope = try optional("cacheScope") { $0.string.flatMap(ModelContextProtocol.Cache.Scope.init(rawValue:)) }
        return ModelContextProtocol.Cache(timeToLive: timeToLive, scope: scope ?? .private)
    }
}

extension ModelContextProtocol.Writer {
    mutating func result(
        _ meta: ModelContextProtocol.Meta?,
        type: String = "complete"
    ) throws(JSON_RPC::JSONRPC.Error) {
        if !version.initializes { string("resultType", type) }
        try node("_meta", meta)
    }

    mutating func cache(_ cache: ModelContextProtocol.Cache) {
        guard !version.initializes else { return }
        duration("ttlMs", cache.timeToLive)
        string("cacheScope", cache.scope.rawValue)
    }
}
