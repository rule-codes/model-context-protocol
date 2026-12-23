public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Failure: ModelContextProtocol.Representable {
        public var id: JSON_RPC::JSONRPC.ID?
        public var error: JSON_RPC::JSONRPC.Error

        public init(id: JSON_RPC::JSONRPC.ID?, error: JSON_RPC::JSONRPC.Error) {
            self.id = id
            self.error = error
        }
    }
}

extension ModelContextProtocol.Failure {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.constant("jsonrpc", JSON_RPC::JSONRPC.version)
        let id = try reader.optional("id") { JSON_RPC::JSONRPC.ID($0) }
        if id == nil, version < .`2025-11-25` { throw ModelContextProtocol.Reader.invalid("missing id") }
        let error = try reader.required("error") { JSON_RPC::JSONRPC.Error($0) }
        self.init(id: id, error: error)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        if id == nil, version < .`2025-11-25` { throw ModelContextProtocol.Reader.invalid("missing id") }
        var writer = ModelContextProtocol.Writer(in: version)
        writer.string("jsonrpc", JSON_RPC::JSONRPC.version)
        writer.put("id", id?.value)
        writer.put("error", error.value)
        return writer.value(keeping: IETF.RFC.`8259`.Object())
    }
}
