public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Completion {
    @frozen public struct Context: ModelContextProtocol.Representable {
        public var arguments: IETF.RFC.`8259`.Object?
        public var other: IETF.RFC.`8259`.Object

        public init(
            arguments: IETF.RFC.`8259`.Object? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.arguments = arguments
            self.other = other
        }
    }
}

extension ModelContextProtocol.Completion.Context {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let arguments: IETF.RFC.`8259`.Object? = try reader.object(ifPresent: "arguments")
        self.init(arguments: arguments, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        writer.object("arguments", arguments)
        return writer.value(keeping: other)
    }
}
