public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Input {
    @frozen public enum Response: ModelContextProtocol.Representable {
        case sampling(ModelContextProtocol.Sampling.CreateMessage.Result)
        case roots(ModelContextProtocol.Root.List.Result)
        case elicitation(ModelContextProtocol.Elicitation.Create.Result)
    }
}

extension ModelContextProtocol.Input.Response {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        try ModelContextProtocol.Reader(value, in: version).require(.`2026-07-28`, "an input response")
        self =
            if value["action"] != nil {
                .elicitation(try ModelContextProtocol.Elicitation.Create.Result(value, in: version))
            } else if value["roots"] != nil {
                .roots(try ModelContextProtocol.Root.List.Result(value, in: version))
            } else {
                .sampling(try ModelContextProtocol.Sampling.CreateMessage.Result(value, in: version))
            }
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        try ModelContextProtocol.Writer(in: version).require(.`2026-07-28`, "an input response")
        switch self {
        case .sampling(let response):
            return try response.value(in: version)

        case .roots(let response):
            var members = IETF.RFC.`8259`.Object()
            if let object = try response.value(in: version).object { members = object }
            members["resultType"] = nil
            return .object(members)

        case .elicitation(let response):
            return try response.value(in: version)
        }
    }
}
