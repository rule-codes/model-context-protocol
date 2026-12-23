public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Completion {
    @frozen public struct Result: ModelContextProtocol.Representable {
        public var completion: ModelContextProtocol.Completion.Values
        public var meta: ModelContextProtocol.Meta?
        public var other: IETF.RFC.`8259`.Object

        public init(
            completion: ModelContextProtocol.Completion.Values,
            meta: ModelContextProtocol.Meta? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.completion = completion
            self.meta = meta
            self.other = other
        }
    }
}

extension ModelContextProtocol.Completion.Result {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let meta = try reader.result()
        let completion: ModelContextProtocol.Completion.Values = try reader.node("completion")
        self.init(completion: completion, meta: meta, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.result(meta)
        try writer.node("completion", completion)
        return writer.value(keeping: other)
    }
}
