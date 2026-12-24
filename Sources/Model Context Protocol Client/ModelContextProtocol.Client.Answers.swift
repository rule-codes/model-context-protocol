import IETF_RFC_8259
public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    // UNFROZEN: a server will ask for more as the protocol grows.
    public struct Answers: Sendable {
        public var sampling:
            (
                @Sendable (ModelContextProtocol.Sampling.CreateMessage) async throws(JSON_RPC::JSONRPC.Error) ->
                    ModelContextProtocol.Sampling.CreateMessage.Result
            )?
        public var elicitation:
            (
                @Sendable (ModelContextProtocol.Elicitation.Create) async throws(JSON_RPC::JSONRPC.Error) ->
                    ModelContextProtocol.Elicitation.Create.Result
            )?
        public var roots: (@Sendable () async throws(JSON_RPC::JSONRPC.Error) -> [ModelContextProtocol.Root])?
        public var capabilities: ModelContextProtocol.Capabilities.Client

        public init(
            capabilities: ModelContextProtocol.Capabilities.Client = ModelContextProtocol.Capabilities.Client(),
            sampling: (
                @Sendable (ModelContextProtocol.Sampling.CreateMessage) async throws(JSON_RPC::JSONRPC.Error) ->
                    ModelContextProtocol.Sampling.CreateMessage.Result
            )? = nil,
            elicitation: (
                @Sendable (ModelContextProtocol.Elicitation.Create) async throws(JSON_RPC::JSONRPC.Error) ->
                    ModelContextProtocol.Elicitation.Create.Result
            )? = nil,
            roots: (@Sendable () async throws(JSON_RPC::JSONRPC.Error) -> [ModelContextProtocol.Root])? = nil
        ) {
            self.capabilities = capabilities
            self.sampling = sampling
            self.elicitation = elicitation
            self.roots = roots
        }
    }
}

extension ModelContextProtocol.Client.Answers {
    public var offered: ModelContextProtocol.Capabilities.Client {
        var offered = capabilities
        offered.sampling = sampling == nil ? nil : capabilities.sampling ?? ModelContextProtocol.Capabilities.Sampling()
        offered.elicitation = elicitation == nil ? nil : capabilities.elicitation ?? ModelContextProtocol.Capabilities.Elicitation()
        offered.roots = roots == nil ? nil : capabilities.roots ?? ModelContextProtocol.Capabilities.Roots()
        return offered
    }

    func response(
        to request: ModelContextProtocol.Input.Request
    ) async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Input.Response {
        do throws(JSON_RPC::JSONRPC.Error) {
            switch request {
            case .sampling(let question):
                if let sampling { return .sampling(try await sampling(question)) }

            case .elicitation(let question):
                if let elicitation { return .elicitation(try await elicitation(question)) }

            case .roots:
                if let roots { return .roots(ModelContextProtocol.Root.List.Result(roots: try await roots())) }
            }
        } catch {
            throw .unanswered(error)
        }
        throw .unasked(request)
    }

    func responses(
        to requests: [String: ModelContextProtocol.Input.Request]?
    ) async throws(ModelContextProtocol.Client.Error) -> [String: ModelContextProtocol.Input.Response]? {
        guard let requests else { return nil }
        var responses: [String: ModelContextProtocol.Input.Response] = [:]
        responses.reserveCapacity(requests.count)
        for (key, request) in requests.sorted(by: { $0.key < $1.key }) {
            responses[key] = try await response(to: request)
        }
        return responses
    }
}
