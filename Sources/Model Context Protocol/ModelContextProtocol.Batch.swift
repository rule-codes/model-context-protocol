public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Batch: ModelContextProtocol.Representable {
        public var messages: [IETF.RFC.`8259`.Value]

        public init(messages: [IETF.RFC.`8259`.Value]) {
            self.messages = messages
        }
    }
}

extension ModelContextProtocol.Batch {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard version == .`2025-03-26`, let array = value.array, !array.isEmpty else {
            throw JSON_RPC::JSONRPC.Error(code: .invalidRequest, message: "Invalid Request")
        }
        self.init(messages: Swift.Array(array))
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        guard version == .`2025-03-26`, !messages.isEmpty else {
            throw JSON_RPC::JSONRPC.Error(code: .invalidRequest, message: "Invalid Request")
        }
        return .array(IETF.RFC.`8259`.Array(messages))
    }
}
