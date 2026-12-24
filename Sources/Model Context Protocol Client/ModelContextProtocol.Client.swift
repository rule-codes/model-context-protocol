public import IETF_RFC_8259
public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol {
    // UNFROZEN: a client will know more of its server as the protocol grows.
    public struct Client: Sendable {
        public let agreement: ModelContextProtocol.Client.Agreement
        let answers: ModelContextProtocol.Client.Answers
        let info: ModelContextProtocol.Implementation
        let exchange:
            @Sendable (JSON_RPC::JSONRPC.Request, ModelContextProtocol.Client.Options) async throws(ModelContextProtocol.Client.Error) ->
                IETF.RFC.`8259`.Value
        let notify: @Sendable (JSON_RPC::JSONRPC.Request) async throws(ModelContextProtocol.Client.Error) -> Void

        public init(
            agreement: ModelContextProtocol.Client.Agreement,
            info: ModelContextProtocol.Implementation,
            answers: ModelContextProtocol.Client.Answers = ModelContextProtocol.Client.Answers(),
            exchange:
                @escaping @Sendable (JSON_RPC::JSONRPC.Request, ModelContextProtocol.Client.Options) async throws(ModelContextProtocol.Client.Error)
                -> IETF.RFC.`8259`.Value,
            notify: @escaping @Sendable (JSON_RPC::JSONRPC.Request) async throws(ModelContextProtocol.Client.Error) -> Void
        ) {
            self.agreement = agreement
            self.info = info
            self.answers = answers
            self.exchange = exchange
            self.notify = notify
        }
    }
}

extension ModelContextProtocol.Client {
    public func ask<Question: ModelContextProtocol.Request>(
        _ question: Question,
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> Question.Answer {
        guard agreement.offers(Question.method) else { throw .unoffered(Question.method) }
        var question = question
        if !agreement.version.initializes {
            var meta = question.meta ?? ModelContextProtocol.Meta()
            meta.clientInfo = info
            meta.clientCapabilities = answers.offered
            question.meta = meta
        }
        let request: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            request = try question.request(id: .number(IETF.RFC.`8259`.Number(0)), in: agreement.version)
        } catch {
            throw .question(error)
        }
        let value = try await exchange(request, options)
        do throws(JSON_RPC::JSONRPC.Error) {
            return try Question.Answer(value, in: agreement.version)
        } catch {
            throw .malformed(error)
        }
    }

    public func tell<News: ModelContextProtocol.Notification>(_ news: News) async throws(ModelContextProtocol.Client.Error) {
        let request: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            request = try news.notification(in: agreement.version)
        } catch {
            throw .question(error)
        }
        try await notify(request)
    }
}

extension ModelContextProtocol.Client {
    static let rounds = 16

    func complete<Question: ModelContextProtocol.Request, Answer>(
        _ question: Question,
        retry: WritableKeyPath<Question, ModelContextProtocol.Input.Retry?>,
        options: ModelContextProtocol.Client.Options
    ) async throws(ModelContextProtocol.Client.Error) -> Answer where Question.Answer == ModelContextProtocol.Input.Reply<Answer> {
        var question = question
        for _ in 0..<Self.rounds {
            switch try await ask(question, options: options) {
            case .complete(let answer):
                return answer

            case .task(let created):
                throw .task(created)

            case .inputRequired(let required):
                question[keyPath: retry] = ModelContextProtocol.Input.Retry(
                    responses: try await answers.responses(to: required.requests),
                    state: required.state
                )
            }
        }
        throw .rounds
    }

    func pages<Element>(
        _ page: (String?) async throws(ModelContextProtocol.Client.Error) -> (elements: [Element], next: String?)
    ) async throws(ModelContextProtocol.Client.Error) -> [Element] {
        var elements: [Element] = []
        var seen: Set<String> = []
        var cursor: String?
        repeat {
            let answer = try await page(cursor)
            elements.append(contentsOf: answer.elements)
            cursor = answer.next
            if let cursor, !seen.insert(cursor).inserted { throw .circle(cursor) }
        } while cursor != nil
        return elements
    }
}

extension ModelContextProtocol.Client {
    public func tools(
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> [ModelContextProtocol.Tool] {
        try await pages { cursor throws(ModelContextProtocol.Client.Error) in
            let page = try await ask(ModelContextProtocol.Tool.List(cursor: cursor), options: options)
            return (page.tools, page.nextCursor)
        }
    }

    public func call(
        _ call: ModelContextProtocol.Tool.Call,
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Tool.Call.Result {
        try await complete(call, retry: \.retry, options: options)
    }

    public func resources(
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> [ModelContextProtocol.Resource] {
        try await pages { cursor throws(ModelContextProtocol.Client.Error) in
            let page = try await ask(ModelContextProtocol.Resource.List(cursor: cursor), options: options)
            return (page.resources, page.nextCursor)
        }
    }

    public func templates(
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> [ModelContextProtocol.Resource.Template] {
        try await pages { cursor throws(ModelContextProtocol.Client.Error) in
            let page = try await ask(ModelContextProtocol.Resource.Template.List(cursor: cursor), options: options)
            return (page.resourceTemplates, page.nextCursor)
        }
    }

    public func read(
        _ read: ModelContextProtocol.Resource.Read,
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Resource.Read.Result {
        try await complete(read, retry: \.retry, options: options)
    }

    public func prompts(
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> [ModelContextProtocol.Prompt] {
        try await pages { cursor throws(ModelContextProtocol.Client.Error) in
            let page = try await ask(ModelContextProtocol.Prompt.List(cursor: cursor), options: options)
            return (page.prompts, page.nextCursor)
        }
    }

    public func prompt(
        _ get: ModelContextProtocol.Prompt.Get,
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Prompt.Get.Result {
        try await complete(get, retry: \.retry, options: options)
    }

    public func complete(
        _ completion: ModelContextProtocol.Completion,
        options: ModelContextProtocol.Client.Options = ModelContextProtocol.Client.Options()
    ) async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Completion.Values {
        try await ask(completion, options: options).completion
    }

    public func listen(to filter: ModelContextProtocol.Subscription.Filter) async throws(ModelContextProtocol.Client.Error) {
        _ = try await ask(
            ModelContextProtocol.Subscription.Listen(notifications: filter),
            options: ModelContextProtocol.Client.Options(limit: .none)
        )
    }
}
