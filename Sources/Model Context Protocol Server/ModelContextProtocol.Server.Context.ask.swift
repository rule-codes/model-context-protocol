import IETF_RFC_8259
public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Server.Context {
    public func sample(
        _ request: ModelContextProtocol.Sampling.CreateMessage,
        as key: String? = nil
    ) async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Sampling.CreateMessage.Result {
        let empty = IETF.RFC.`8259`.Object()
        let tools = request.tools != nil || request.toolChoice != nil
        try require(
            capabilities.sampling != nil && (!tools || capabilities.sampling?.tools != nil),
            ModelContextProtocol.Capabilities.Client(
                sampling: ModelContextProtocol.Capabilities.Sampling(tools: tools ? empty : nil)
            ),
            "sampling"
        )
        let reply = try await ask(request, .sampling(request), as: key) { response in
            guard case .sampling(let result) = response else { return nil }
            return .complete(result)
        }
        return try complete(reply)
    }

    public func elicit(
        _ request: ModelContextProtocol.Elicitation.Create,
        as key: String? = nil
    ) async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Elicitation.Create.Result {
        let empty = IETF.RFC.`8259`.Object()
        let offered = capabilities.elicitation
        switch request.mode {
        case .form:
            try require(
                offered != nil && (offered?.form != nil || offered?.url == nil),
                ModelContextProtocol.Capabilities.Client(
                    elicitation: ModelContextProtocol.Capabilities.Elicitation(form: empty)
                ),
                "elicitation"
            )

        case .url:
            try require(
                offered?.url != nil,
                ModelContextProtocol.Capabilities.Client(
                    elicitation: ModelContextProtocol.Capabilities.Elicitation(url: empty)
                ),
                "elicitation at a URL"
            )
        }
        let reply = try await ask(request, .elicitation(request), as: key) { response in
            guard case .elicitation(let result) = response else { return nil }
            return .complete(result)
        }
        return try complete(reply)
    }

    public func roots(
        as key: String? = nil
    ) async throws(JSON_RPC::JSONRPC.Error) -> [ModelContextProtocol.Root] {
        try require(
            capabilities.roots != nil,
            ModelContextProtocol.Capabilities.Client(roots: ModelContextProtocol.Capabilities.Roots()),
            "roots"
        )
        let request = ModelContextProtocol.Root.List()
        return try await ask(request, .roots(request), as: key) { response in
            guard case .roots(let result) = response else { return nil }
            return result
        }.roots
    }
}

extension ModelContextProtocol.Server.Context {
    func require(
        _ isOffered: Bool,
        _ needed: ModelContextProtocol.Capabilities.Client,
        _ what: String
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard !isOffered else { return }
        guard !version.initializes else {
            throw JSON_RPC::JSONRPC.Error(code: .internalError, message: "The client does not support \(what)")
        }
        throw JSON_RPC::JSONRPC.Error(
            code: .missingRequiredClientCapability,
            message: "Missing required client capability: \(what)",
            data: try ModelContextProtocol.Capabilities.Missing(requiredCapabilities: needed).value(in: version)
        )
    }

    func ask<Question: ModelContextProtocol.Request>(
        _ question: Question,
        _ request: ModelContextProtocol.Input.Request,
        as key: String?,
        reading: (ModelContextProtocol.Input.Response) -> Question.Answer?
    ) async throws(JSON_RPC::JSONRPC.Error) -> Question.Answer {
        guard let exchange else { throw .gone }
        guard version.initializes else {
            let key = exchange.key(of: Question.method, named: key)
            if let answer = exchange.memory?.answers[key].flatMap(reading) { return answer }
            exchange.need(request, as: key)
            throw JSON_RPC::JSONRPC.Error(code: .internalError, message: "The client is asked for input")
        }
        return try await exchange.ask(question)
    }

    func complete<Result: ModelContextProtocol.Representable>(
        _ reply: ModelContextProtocol.Input.Reply<Result>
    ) throws(JSON_RPC::JSONRPC.Error) -> Result {
        guard case .complete(let result) = reply else {
            throw JSON_RPC::JSONRPC.Error(code: .internalError, message: "The client did not answer the question")
        }
        return result
    }
}
