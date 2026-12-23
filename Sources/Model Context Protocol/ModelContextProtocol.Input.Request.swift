public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Input {
    @frozen public enum Request: ModelContextProtocol.Representable {
        case sampling(ModelContextProtocol.Sampling.CreateMessage)
        case roots(ModelContextProtocol.Root.List)
        case elicitation(ModelContextProtocol.Elicitation.Create)
    }
}

extension ModelContextProtocol.Input.Request {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        try reader.require(.`2026-07-28`, "an input request")
        let method = ModelContextProtocol.Method(rawValue: try reader.string("method"))
        let params = reader.take("params") ?? .object(IETF.RFC.`8259`.Object())
        switch method {
        case .samplingCreateMessage:
            self = .sampling(try ModelContextProtocol.Sampling.CreateMessage(params, in: version))

        case .rootsList:
            self = .roots(try ModelContextProtocol.Root.List(params, in: version))

        case .elicitationCreate:
            self = .elicitation(try ModelContextProtocol.Elicitation.Create(params, in: version))

        default:
            throw ModelContextProtocol.Reader.invalid("unknown input request")
        }
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.require(.`2026-07-28`, "an input request")
        let params: IETF.RFC.`8259`.Value
        switch self {
        case .sampling(let request):
            writer.string("method", ModelContextProtocol.Method.samplingCreateMessage.rawValue)
            params = try request.value(in: version)

        case .roots(let request):
            writer.string("method", ModelContextProtocol.Method.rootsList.rawValue)
            params = try request.value(in: version)

        case .elicitation(let request):
            writer.string("method", ModelContextProtocol.Method.elicitationCreate.rawValue)
            params = try request.value(in: version)
        }
        if params.object?.isEmpty == false { writer.put("params", params) }
        return writer.value(keeping: IETF.RFC.`8259`.Object())
    }
}
