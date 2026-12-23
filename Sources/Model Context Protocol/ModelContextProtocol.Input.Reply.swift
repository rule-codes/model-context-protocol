public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Input {
    @frozen public enum Reply<Result: ModelContextProtocol.Representable>: ModelContextProtocol.Representable {
        case complete(Result)
        case inputRequired(ModelContextProtocol.Input.Required)
        case task(ModelContextProtocol.Task.Created)
    }
}

extension ModelContextProtocol.Input.Reply {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        if !version.initializes, value["resultType"]?.string == "input_required" {
            self = .inputRequired(try ModelContextProtocol.Input.Required(value, in: version))
        } else if version == .`2025-11-25`, value["task"]?.object != nil {
            self = .task(try ModelContextProtocol.Task.Created(value, in: version))
        } else {
            self = .complete(try Result(value, in: version))
        }
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        switch self {
        case .complete(let result): try result.value(in: version)
        case .inputRequired(let required): try required.value(in: version)
        case .task(let created): try created.value(in: version)
        }
    }
}
