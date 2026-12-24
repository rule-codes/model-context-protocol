import IETF_RFC_8259
import JSON_RPC

extension ModelContextProtocol.Meta {

    package enum Key {
    }
}

extension ModelContextProtocol.Meta.Key {
    package static let protocolVersion = "io.modelcontextprotocol/protocolVersion"
    package static let clientInfo = "io.modelcontextprotocol/clientInfo"
    package static let clientCapabilities = "io.modelcontextprotocol/clientCapabilities"
    package static let logLevel = "io.modelcontextprotocol/logLevel"
    package static let serverInfo = "io.modelcontextprotocol/serverInfo"
    package static let subscriptionID = "io.modelcontextprotocol/subscriptionId"
    package static let relatedTask = "io.modelcontextprotocol/related-task"
}
