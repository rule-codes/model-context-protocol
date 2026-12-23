public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Tool {
    @frozen public struct Execution: ModelContextProtocol.Representable {
        public var taskSupport: ModelContextProtocol.Tool.Execution.Support?
        public var other: IETF.RFC.`8259`.Object

        public init(
            taskSupport: ModelContextProtocol.Tool.Execution.Support? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.taskSupport = taskSupport
            self.other = other
        }
    }
}

extension ModelContextProtocol.Tool.Execution {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let support = try reader.optional("taskSupport") {
            $0.string.flatMap(ModelContextProtocol.Tool.Execution.Support.init(rawValue:))
        }
        self.init(taskSupport: support, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        try writer.node("taskSupport", taskSupport)
        return writer.value(keeping: other)
    }
}
