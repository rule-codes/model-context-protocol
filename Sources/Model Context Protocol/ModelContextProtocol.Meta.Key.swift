import IETF_RFC_8259
import JSON_RPC

extension ModelContextProtocol.Meta {

    enum Key {
    }
}

extension ModelContextProtocol.Meta.Key {
    static let protocolVersion = "io.modelcontextprotocol/protocolVersion"
    static let clientInfo = "io.modelcontextprotocol/clientInfo"
    static let clientCapabilities = "io.modelcontextprotocol/clientCapabilities"
    static let logLevel = "io.modelcontextprotocol/logLevel"
    static let serverInfo = "io.modelcontextprotocol/serverInfo"
    static let subscriptionID = "io.modelcontextprotocol/subscriptionId"
    static let relatedTask = "io.modelcontextprotocol/related-task"
}
