public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Progress {
    @frozen public enum Token: ModelContextProtocol.Representable {
        case string(String)
        case number(Int)
    }
}

extension ModelContextProtocol.Progress.Token {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        if let string = value.string {
            self = .string(string)
        } else if let number = value.number?.int {
            self = .number(number)
        } else {
            throw JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "invalid progress token")
        }
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        switch self {
        case .string(let string): .string(string)
        case .number(let number): .number(IETF.RFC.`8259`.Number(number))
        }
    }
}
