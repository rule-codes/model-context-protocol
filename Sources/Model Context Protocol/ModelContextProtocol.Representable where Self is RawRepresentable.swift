public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Representable where Self: RawRepresentable, RawValue == String {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let result = value.string.flatMap(Self.init(rawValue:)) else {
            throw JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "unknown value")
        }
        self = result
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        .string(rawValue)
    }
}
