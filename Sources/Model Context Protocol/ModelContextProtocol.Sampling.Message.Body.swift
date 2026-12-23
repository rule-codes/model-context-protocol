public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Sampling.Message {
    @frozen public enum Body: ModelContextProtocol.Representable {
        case block(ModelContextProtocol.Sampling.Block)
        case blocks([ModelContextProtocol.Sampling.Block])
    }
}

extension ModelContextProtocol.Sampling.Message.Body {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let array = value.array else {
            self = .block(try ModelContextProtocol.Sampling.Block(value, in: version))
            return
        }
        guard version >= .`2025-11-25` else {
            throw ModelContextProtocol.Reader.invalid("a list of content is not in revision \(version)")
        }
        var blocks: [ModelContextProtocol.Sampling.Block] = []
        blocks.reserveCapacity(array.count)
        for element in array {
            blocks.append(try ModelContextProtocol.Sampling.Block(element, in: version))
        }
        self = .blocks(blocks)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        switch self {
        case .block(let block):
            return try block.value(in: version)

        case .blocks(let blocks):
            guard version >= .`2025-11-25` else {
                throw ModelContextProtocol.Reader.invalid("a list of content is not in revision \(version)")
            }
            var values: [IETF.RFC.`8259`.Value] = []
            values.reserveCapacity(blocks.count)
            for block in blocks {
                values.append(try block.value(in: version))
            }
            return .array(IETF.RFC.`8259`.Array(values))
        }
    }
}
