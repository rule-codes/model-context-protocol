public import IETF_RFC_8259
public import JSON_RPC

extension LinuxFoundation.ModelContextProtocol.Initialize {
    @frozen public struct Parameters: Sendable, Hashable {
        public var protocolVersion: LinuxFoundation.ModelContextProtocol.Version
        public var clientInfo: LinuxFoundation.ModelContextProtocol.Implementation?

        public init(protocolVersion: LinuxFoundation.ModelContextProtocol.Version, clientInfo: LinuxFoundation.ModelContextProtocol.Implementation? = nil) {
            self.protocolVersion = protocolVersion
            self.clientInfo = clientInfo
        }
    }
}

extension LinuxFoundation.ModelContextProtocol.Initialize.Parameters {
    public init(_ params: IETF.RFC.`8259`.Value?) throws(JSON_RPC::JSON_RPC.Error) {
        guard let version = params?["protocolVersion"]?.string else {
            throw JSON_RPC::JSON_RPC.Error(code: .invalidParams, message: "missing protocolVersion")
        }
        let client = params?["clientInfo"]
        let clientInfo = client?["name"]?.string.flatMap { name in
            client?["version"]?.string.map {
                LinuxFoundation.ModelContextProtocol.Implementation(name: name, version: $0, title: client?["title"]?.string)
            }
        }
        self.init(protocolVersion: LinuxFoundation.ModelContextProtocol.Version(rawValue: version), clientInfo: clientInfo)
    }
}
