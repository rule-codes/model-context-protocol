import Async_Promise
import Cardinal
import IETF_RFC_3986
import IETF_RFC_8259
import JSON
import JSON_RPC
import Model_Context_Protocol
import Synchronization

extension ModelContextProtocol.Server.Connection {
    func result(
        of call: ModelContextProtocol.Server.Call
    ) async throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let version = call.exchange.version
        let method = ModelContextProtocol.Method(rawValue: call.request.method)
        guard method.revisions?.contains(version) == true, offers(method, in: version) else { throw .unknownMethod }
        let value = try await value(of: call, method)
        guard !version.initializes else { return value }
        let info = try instance.server.info.value(in: version)
        return value.marked(ModelContextProtocol.Meta.Key.serverInfo, info)
    }

    private func offers(_ method: ModelContextProtocol.Method, in version: ModelContextProtocol.Version) -> Bool {
        let offer = instance.offer
        return switch method {
        case .ping, .discover: true
        case .toolsList, .toolsCall: offer.tools
        case .resourcesList, .resourceTemplatesList, .resourcesRead: offer.resources
        case .resourcesSubscribe, .resourcesUnsubscribe: offer.resources && isLive
        case .promptsList, .promptsGet: offer.prompts
        case .completionComplete: offer.completions
        case .loggingSetLevel: offer.logs
        case .subscriptionsListen: isLive
        case .tasksGet, .tasksResult, .tasksList, .tasksCancel: offer.tasks && isLive
        default: false
        }
    }

    private func value(
        of call: ModelContextProtocol.Server.Call,
        _ method: ModelContextProtocol.Method
    ) async throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let version = call.exchange.version
        let parameters = call.request.params?.value ?? .object(IETF.RFC.`8259`.Object())
        let server = instance.server
        switch method {
        case .ping: return .object(IETF.RFC.`8259`.Object())

        case .discover:
            return try ModelContextProtocol.Discover.Result(
                supportedVersions: server.versions.sorted(by: >),
                capabilities: instance.offer.capabilities(isLive: isLive, in: version),
                instructions: server.instructions,
                cache: server.cache
            ).value(in: version)

        case .toolsList:
            let page = try server.page(
                server.tools.map(\.definition),
                from: try ModelContextProtocol.Tool.List(parameters, in: version).cursor
            )
            return try ModelContextProtocol.Tool.List.Result(
                tools: page.items,
                nextCursor: page.next,
                cache: server.cache
            ).value(in: version)

        case .toolsCall: return try await tool(try ModelContextProtocol.Tool.Call(parameters, in: version), of: server, in: call)

        case .resourcesList:
            let page = try server.page(
                server.resources.map(\.definition),
                from: try ModelContextProtocol.Resource.List(parameters, in: version).cursor
            )
            return try ModelContextProtocol.Resource.List.Result(
                resources: page.items,
                nextCursor: page.next,
                cache: server.cache
            ).value(in: version)

        case .resourceTemplatesList:
            let page = try server.page(
                server.templates.map(\.definition),
                from: try ModelContextProtocol.Resource.Template.List(parameters, in: version).cursor
            )
            return try ModelContextProtocol.Resource.Template.List.Result(
                resourceTemplates: page.items,
                nextCursor: page.next,
                cache: server.cache
            ).value(in: version)

        case .resourcesRead:
            try Self.named(parameters, in: version)
            let uri = try ModelContextProtocol.Resource.Read(parameters, in: version).uri
            return try await reply(in: call.exchange) { () throws(JSON_RPC::JSONRPC.Error) in
                guard let result = try await server.read(uri, self.context(of: call)) else {
                    throw .missing(resource: uri.value, in: version)
                }
                return result
            }

        case .resourcesSubscribe:
            try Self.named(parameters, in: version)
            let uri = try ModelContextProtocol.Resource.Subscribe(parameters, in: version).uri
            guard server.holds(uri) else { throw .missing(resource: uri.value, in: version) }
            state.withLock { _ = $0.subscriptions.insert(uri.value) }
            return .object(IETF.RFC.`8259`.Object())

        case .resourcesUnsubscribe:
            let uri = try ModelContextProtocol.Resource.Unsubscribe(parameters, in: version).uri
            state.withLock { _ = $0.subscriptions.remove(uri.value) }
            return .object(IETF.RFC.`8259`.Object())

        case .promptsList:
            let page = try server.page(
                server.prompts.map(\.definition),
                from: try ModelContextProtocol.Prompt.List(parameters, in: version).cursor
            )
            return try ModelContextProtocol.Prompt.List.Result(
                prompts: page.items,
                nextCursor: page.next,
                cache: server.cache
            ).value(in: version)

        case .promptsGet:
            let get = try ModelContextProtocol.Prompt.Get(parameters, in: version)
            return try await reply(in: call.exchange) { () throws(JSON_RPC::JSONRPC.Error) in
                try await server.prompt(get, self.context(of: call))
            }

        case .completionComplete:
            let completion = try ModelContextProtocol.Completion(parameters, in: version)
            return try await server.complete(completion, context(of: call)).value(in: version)

        case .loggingSetLevel:
            let level = try ModelContextProtocol.Logging.SetLevel(parameters, in: version).level
            state.withLock { $0.level = level }
            return .object(IETF.RFC.`8259`.Object())

        case .subscriptionsListen:
            return try await listen(try ModelContextProtocol.Subscription.Listen(parameters, in: version), in: call)

        case .tasksGet:
            return try work(try ModelContextProtocol.Task.Get(parameters, in: version).taskID, server).work.task.value(in: version)

        case .tasksResult:
            return try await payload(try ModelContextProtocol.Task.Payload(parameters, in: version).taskID, server, in: call)

        case .tasksCancel:
            return try cancel(try ModelContextProtocol.Task.Cancel(parameters, in: version).taskID, server).value(in: version)

        case .tasksList:
            sweep(server)
            let page = try server.page(
                state.withLock { state in state.order.compactMap { state.works[$0]?.work.task } },
                from: try ModelContextProtocol.Task.List(parameters, in: version).cursor
            )
            return try ModelContextProtocol.Task.List.Result(tasks: page.items, nextCursor: page.next).value(in: version)

        default: throw .unknownMethod
        }
    }
}

extension ModelContextProtocol.Server.Connection {
    private func context(
        of call: ModelContextProtocol.Server.Call,
        in exchange: ModelContextProtocol.Server.Exchange? = nil
    ) -> ModelContextProtocol.Server.Context {
        let version = call.exchange.version
        let (client, capabilities) = state.withLock { ($0.client, $0.capabilities) }
        return ModelContextProtocol.Server.Context(
            version: version,
            client: version.initializes ? client : call.meta?.clientInfo,
            capabilities: version.initializes ? capabilities : call.meta?.clientCapabilities ?? .init(),
            meta: call.meta,
            exchange: exchange ?? call.exchange
        )
    }

    private func reply<Result: ModelContextProtocol.Representable>(
        in exchange: ModelContextProtocol.Server.Exchange,
        _ handle: () async throws(JSON_RPC::JSONRPC.Error) -> Result
    ) async throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let outcome: Swift::Result<Result, JSON_RPC::JSONRPC.Error>
        do throws(JSON_RPC::JSONRPC.Error) { outcome = .success(try await handle()) } catch { outcome = .failure(error) }
        let needed = exchange.needed
        guard needed.isEmpty else {
            return try ModelContextProtocol.Input.Required(
                requests: needed,
                state: try exchange.memory?.state(in: exchange.version, sealed: instance.server.seal)
            ).value(in: exchange.version)
        }
        return try outcome.get().value(in: exchange.version)
    }

    private func tool(
        _ request: ModelContextProtocol.Tool.Call,
        of server: ModelContextProtocol.Server,
        in call: ModelContextProtocol.Server.Call
    ) async throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        guard let tool = server.tools.first(where: { $0.definition.name == request.name }) else {
            throw .invalid("Unknown tool: \(request.name)")
        }
        let arguments = JSON(.object(request.arguments ?? IETF.RFC.`8259`.Object()))
        if let tasks = server.tasks, isLive, call.exchange.version == .`2025-11-25` {
            let support = tool.definition.execution?.taskSupport ?? .forbidden
            guard request.task == nil ? support != .required : support != .forbidden else {
                throw JSON_RPC::JSONRPC.Error(
                    code: .methodNotFound,
                    message: request.task == nil ? "The tool runs only as a task" : "The tool does not run as a task"
                )
            }
            if let task = request.task {
                return try begin(tool, arguments, tasks, milliseconds: task.milliseconds, for: call)
            }
        }
        return try await reply(in: call.exchange) { () throws(JSON_RPC::JSONRPC.Error) in
            try await tool.answer(arguments, self.context(of: call))
        }
    }

    private func listen(
        _ request: ModelContextProtocol.Subscription.Listen,
        in call: ModelContextProtocol.Server.Call
    ) async throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let offer = instance.offer
        let asked = request.notifications
        let exchange = call.exchange
        let listener = ModelContextProtocol.Server.Listener(
            id: call.id,
            filter: ModelContextProtocol.Subscription.Filter(
                toolsListChanged: offer.tools ? asked.toolsListChanged : nil,
                promptsListChanged: offer.prompts ? asked.promptsListChanged : nil,
                resourcesListChanged: offer.resources ? asked.resourcesListChanged : nil,
                resourceSubscriptions: offer.resources ? asked.resourceSubscriptions : nil
            ),
            version: call.exchange.version,
            send: { if exchange.isOpen { exchange.send($0) } }
        )
        let isClosed = state.withLock { state in
            state.listeners[call.id] = listener
            return state.isClosed
        }
        defer { state.withLock { $0.listeners[call.id] = nil } }
        if isClosed { listener.end.open() }
        listener.acknowledge()
        await withTaskCancellationHandler {
            await listener.end.wait()
        } onCancel: {
            listener.end.open()
        }
        call.exchange.notify(ModelContextProtocol.Cancellation(requestID: call.id))
        return try ModelContextProtocol.Empty(meta: listener.meta).value(in: call.exchange.version)
    }
}

extension ModelContextProtocol.Server.Connection {
    private func begin(
        _ tool: ModelContextProtocol.Server.Tool,
        _ arguments: JSON,
        _ tasks: ModelContextProtocol.Server.Tasks,
        milliseconds: Int?,
        for call: ModelContextProtocol.Server.Call
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        sweep(instance.server)
        let version = call.exchange.version
        let send = send
        let work = try ModelContextProtocol.Server.Work(tasks, milliseconds: milliseconds) { task in
            if let line = Self.line(ModelContextProtocol.Task.Changed(task: task), in: version) { send(line) }
        }
        let exchange = ModelContextProtocol.Server.Exchange(version: version, work: work, connection: self, send: send)
        let isTaken = state.withLock { state in
            guard !state.isClosed, state.works.values.count(where: { !$0.work.isOver }) < Int(clamping: tasks.limit) else { return false }
            state.works[work.id] = (work, exchange)
            state.order.append(work.id)
            return true
        }
        guard isTaken else {
            throw JSON_RPC::JSONRPC.Error(code: .internalError, message: "Too many tasks are running")
        }
        let created = work.task
        let context = context(of: call, in: exchange)
        exchange.hold(
            _Concurrency::Task {
                do throws(JSON_RPC::JSONRPC.Error) {
                    let result = try await tool.answer(arguments, context)
                    let value = try result.value(in: version)
                    let text = result.content.lazy.compactMap { if case .text(let text) = $0 { text.text } else { nil } }.first
                    let isFailed = result.isError == true
                    work.end(isFailed ? .failed : .completed, .success(value), message: isFailed ? text : nil)
                } catch {
                    work.end(.failed, .failure(error), message: error.message)
                }
                _ = exchange.finish()
            }
        )
        return try ModelContextProtocol.Task.Created(task: created).value(in: version)
    }

    private func sweep(_ server: ModelContextProtocol.Server) {
        guard let now = server.tasks?.now() else { return }
        let expired = state.withLock { state in
            let expired = state.works.filter { $0.value.work.isExpired(at: now) }
            for id in expired.keys { state.works[id] = nil }
            state.order.removeAll { expired[$0] != nil }
            return expired.values
        }
        for (work, exchange) in expired {
            exchange.cancel()
            work.end(.cancelled, .failure(.cancelled))
        }
    }

    private func work(
        _ id: String,
        _ server: ModelContextProtocol.Server
    ) throws(JSON_RPC::JSONRPC.Error) -> (work: ModelContextProtocol.Server.Work, exchange: ModelContextProtocol.Server.Exchange) {
        sweep(server)
        guard let found = state.withLock({ $0.works[id] }) else { throw .invalid("Task not found") }
        return found
    }

    private func cancel(
        _ id: String,
        _ server: ModelContextProtocol.Server
    ) throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Task {
        let (work, exchange) = try work(id, server)
        guard let task = work.end(.cancelled, .failure(.cancelled)) else {
            throw .invalid("Cannot cancel a task that is over: \(work.task.status.rawValue)")
        }
        exchange.cancel()
        return task
    }

    private func payload(
        _ id: String,
        _ server: ModelContextProtocol.Server,
        in call: ModelContextProtocol.Server.Call
    ) async throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let work = try work(id, server).work
        work.open(call.id, call.exchange.send)
        defer { work.close(call.id) }
        let waiting = Async.Promise<Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>>()
        work.tell(waiting)
        let result = await withTaskCancellationHandler {
            await waiting.value()
        } onCancel: {
            waiting.fulfill(.failure(.cancelled))
        }
        return try result.get().marked(
            ModelContextProtocol.Meta.Key.relatedTask,
            .object(["taskId": .string(id)])
        )
    }
}
