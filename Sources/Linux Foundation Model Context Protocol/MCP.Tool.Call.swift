public import IETF_RFC_8259
public import JSON_RPC

extension LinuxFoundation.ModelContextProtocol.Tool {
    @frozen public struct Call: Sendable, Hashable {
        public var name: String
        public var arguments: IETF.RFC.`8259`.Object

        public init(name: String, arguments: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()) {
            self.name = name
            self.arguments = arguments
        }
    }
}

extension LinuxFoundation.ModelContextProtocol.Tool.Call {
    public init(_ params: IETF.RFC.`8259`.Value?) throws(JSON_RPC::JSON_RPC.Error) {
        guard let name = params?["name"]?.string else {
            throw JSON_RPC::JSON_RPC.Error(code: .invalidParams, message: "missing tool name")
        }
        self.init(name: name, arguments: params?["arguments"]?.object ?? IETF.RFC.`8259`.Object())
    }
}
