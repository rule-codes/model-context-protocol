internal import IETF_RFC_8259
internal import JSON_RPC

extension ModelContextProtocol.Input {
    @frozen public struct Retry: Hashable, Sendable {
        public var responses: [String: ModelContextProtocol.Input.Response]?
        public var state: String?

        public init(responses: [String: ModelContextProtocol.Input.Response]? = nil, state: String? = nil) {
            self.responses = responses
            self.state = state
        }
    }
}

extension ModelContextProtocol.Reader {
    mutating func retry() throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Input.Retry? {
        guard !version.initializes else { return nil }
        let responses: [String: ModelContextProtocol.Input.Response]? = try map(ifPresent: "inputResponses")
        let state = try string(ifPresent: "requestState")
        guard responses != nil || state != nil else { return nil }
        return ModelContextProtocol.Input.Retry(responses: responses, state: state)
    }
}

extension ModelContextProtocol.Writer {
    mutating func retry(_ retry: ModelContextProtocol.Input.Retry?) throws(JSON_RPC::JSONRPC.Error) {
        guard !version.initializes, let retry else { return }
        try map("inputResponses", retry.responses)
        string("requestState", retry.state)
    }
}
