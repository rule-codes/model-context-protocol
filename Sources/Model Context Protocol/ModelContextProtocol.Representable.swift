public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    public protocol Representable: Hashable, Sendable {
        init(_ value: IETF.RFC.`8259`.Value, in version: ModelContextProtocol.Version) throws(JSON_RPC::JSONRPC.Error)

        func value(
            in version: ModelContextProtocol.Version
        ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value
    }
}
