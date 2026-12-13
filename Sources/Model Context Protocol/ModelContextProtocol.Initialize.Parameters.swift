public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Initialize {
    @frozen public struct Parameters: Sendable, Hashable {
        public var protocolVersion: ModelContextProtocol.Version
        public var clientInfo: ModelContextProtocol.Implementation?

        public init(protocolVersion: ModelContextProtocol.Version, clientInfo: ModelContextProtocol.Implementation? = nil) {
            self.protocolVersion = protocolVersion
            self.clientInfo = clientInfo
        }
    }
}

extension ModelContextProtocol.Initialize.Parameters {
    public init(_ params: IETF.RFC.`8259`.Value?) throws(JSON_RPC::JSON_RPC.Error) {
        guard let version = params?["protocolVersion"]?.string else {
            throw JSON_RPC::JSON_RPC.Error(code: .invalidParams, message: "missing protocolVersion")
        }
        let client = params?["clientInfo"]
        let clientInfo = client?["name"]?.string.flatMap { name in
            client?["version"]?.string.map {
                ModelContextProtocol.Implementation(name: name, version: $0, title: client?["title"]?.string)
            }
        }
        self.init(protocolVersion: ModelContextProtocol.Version(rawValue: version), clientInfo: clientInfo)
    }
}
