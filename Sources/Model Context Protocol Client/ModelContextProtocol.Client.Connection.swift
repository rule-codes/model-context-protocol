import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol

extension ModelContextProtocol.Client {
    actor Connection {
        let transport: ModelContextProtocol.Client.Transport
        let settings: ModelContextProtocol.Client.Settings
        let sleep: @Sendable (Duration) async -> Bool
        var version: ModelContextProtocol.Version
        var last = 0
        var waiting: [JSON_RPC::JSONRPC.ID: Waiting] = [:]
        var answering: [JSON_RPC::JSONRPC.ID: _Concurrency::Task<Void, Never>] = [:]
        var withdrawing: [JSON_RPC::JSONRPC.ID: _Concurrency::Task<Void, Never>] = [:]
        var end: ModelContextProtocol.Client.Error?

        init(
            transport: ModelContextProtocol.Client.Transport,
            settings: ModelContextProtocol.Client.Settings,
            sleep: @escaping @Sendable (Duration) async -> Bool
        ) {
            self.transport = transport
            self.settings = settings
            self.sleep = sleep
            self.version = settings.versions.max() ?? .`2025-11-25`
        }
    }
}

extension ModelContextProtocol.Client.Connection {
    func agree(on version: ModelContextProtocol.Version) {
        self.version = version
    }

    func open(
        _ progress: (@Sendable (ModelContextProtocol.Progress) -> Void)?
    ) throws(ModelContextProtocol.Client.Error) -> (
        number: Int, answer: AsyncStream<Swift::Result<IETF.RFC.`8259`.Value, ModelContextProtocol.Client.Error>>
    ) {
        if let end { throw end }
        last += 1
        let (answer, continuation) = ModelContextProtocol.Client.channel(
            of: Swift::Result<IETF.RFC.`8259`.Value, ModelContextProtocol.Client.Error>.self
        )
        waiting[.number(IETF.RFC.`8259`.Number(last))] = Waiting(answer: continuation, progress: progress)
        return (last, answer)
    }

    func settle(
        _ id: JSON_RPC::JSONRPC.ID,
        _ result: Swift::Result<IETF.RFC.`8259`.Value, ModelContextProtocol.Client.Error>
    ) {
        guard let waiting = waiting.removeValue(forKey: id) else { return }
        waiting.answer.yield(result)
        waiting.answer.finish()
    }

    func stop(_ error: ModelContextProtocol.Client.Error) {
        guard end == nil else { return }
        end = error
        for id in Array(waiting.keys) { settle(id, .failure(error)) }
        for task in answering.values { task.cancel() }
    }

    nonisolated func close() async {
        await stop(.ended)
        await transport.close()
        for task in await leftovers() {
            task.cancel()
            await task.value
        }
    }

    private func leftovers() -> [_Concurrency::Task<Void, Never>] {
        defer {
            answering = [:]
            withdrawing = [:]
        }
        return Array(answering.values) + Array(withdrawing.values)
    }
}

extension ModelContextProtocol.Client.Connection {
    static func addressed(_ request: JSON_RPC::JSONRPC.Request, number: Int, isFollowed: Bool) -> JSON_RPC::JSONRPC.Request {
        var request = request
        request.id = .number(IETF.RFC.`8259`.Number(number))
        guard isFollowed else { return request }
        var parameters = request.params?.value.object ?? IETF.RFC.`8259`.Object()
        var meta = parameters["_meta"]?.object ?? IETF.RFC.`8259`.Object()
        meta["progressToken"] = .number(IETF.RFC.`8259`.Number(number))
        parameters["_meta"] = .object(meta)
        request.params = .byName(parameters)
        return request
    }

    nonisolated func exchange(
        _ request: JSON_RPC::JSONRPC.Request,
        _ options: ModelContextProtocol.Client.Options
    ) async throws(ModelContextProtocol.Client.Error) -> IETF.RFC.`8259`.Value {
        let (number, answer) = try await open(options.progress)
        let message = Self.addressed(request, number: number, isFollowed: options.progress != nil).value
        let limit: Duration? =
            switch options.limit {
            case .standard: settings.limit
            case .after(let duration): duration
            case .none: nil
            }
        let result = await outcome(of: message, answer: answer, within: limit)
        let id = JSON_RPC::JSONRPC.ID.number(IETF.RFC.`8259`.Number(number))
        await settle(id, .failure(.cancelled))
        switch result {
        case .success(let value): return value

        case .failure(let failure):
            let error = _Concurrency::Task.isCancelled ? .cancelled : failure
            if error == .cancelled || error == .expired { await withdraw(id, of: request.method, because: error) }
            throw error
        }
    }

    nonisolated func outcome(
        of message: IETF.RFC.`8259`.Value,
        answer: AsyncStream<Swift::Result<IETF.RFC.`8259`.Value, ModelContextProtocol.Client.Error>>,
        within limit: Duration?
    ) async -> Swift::Result<IETF.RFC.`8259`.Value, ModelContextProtocol.Client.Error> {
        await withTaskGroup(of: Event.self) { group in
            defer { group.cancelAll() }
            group.addTask { [transport] in
                do throws(ModelContextProtocol.Client.Error) {
                    try await transport.send(message)
                    return .sent
                } catch {
                    return .settled(.failure(error))
                }
            }
            group.addTask {
                for await result in answer { return .settled(result) }
                return .settled(.failure(.cancelled))
            }
            if let limit {
                group.addTask { [sleep] in await sleep(limit) ? .settled(.failure(.expired)) : .sent }
            }
            for await event in group {
                if case .settled(let result) = event { return result }
            }
            return .failure(.cancelled)
        }
    }

    func withdraw(_ id: JSON_RPC::JSONRPC.ID, of method: String, because error: ModelContextProtocol.Client.Error) {
        let method = ModelContextProtocol.Method(rawValue: method)
        guard end == nil, method != .initialize, method != .discover else { return }
        let news: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            news = try ModelContextProtocol.Cancellation(
                requestID: id,
                reason: error == .expired ? "The time limit passed." : nil
            ).notification(in: version)
        } catch {
            return
        }
        withdrawing[id] = _Concurrency::Task {
            await self.attempt(news.value)
            self.withdrawing[id] = nil
        }
    }

    nonisolated func attempt(_ message: IETF.RFC.`8259`.Value) async {
        do throws(ModelContextProtocol.Client.Error) {
            try await transport.send(message)
        } catch {
            return
        }
    }
}

extension ModelContextProtocol.Client.Connection {
    nonisolated func read() async {
        var failure = ModelContextProtocol.Client.Error.ended
        do throws(ModelContextProtocol.Client.Error) {
            while let message = try await transport.receive() {
                await take(message)
            }
        } catch {
            failure = error
        }
        await stop(failure)
    }

    func take(_ message: IETF.RFC.`8259`.Value) {
        if let batch = message.array {
            for message in batch where message.array == nil { take(message) }
        } else if message["method"] != nil {
            hear(message)
        } else {
            receive(message)
        }
    }

    private func receive(_ message: IETF.RFC.`8259`.Value) {
        let response: JSON_RPC::JSONRPC.Response
        do throws(JSON_RPC::JSONRPC.Error) {
            response = try JSON_RPC::JSONRPC.Response(message)
        } catch {
            if let id = message["id"].flatMap(JSON_RPC::JSONRPC.ID.init) { settle(id, .failure(.malformed(error))) }
            return
        }
        settle(response.id, response.result.mapError { .refused($0) })
    }

    private func hear(_ message: IETF.RFC.`8259`.Value) {
        let request: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            request = try JSON_RPC::JSONRPC.Request(message)
        } catch {
            return
        }
        if let id = request.id {
            answer(request, id)
        } else if request.method == ModelContextProtocol.Method.progress.rawValue {
            follow(request)
        } else if request.method == ModelContextProtocol.Method.cancelled.rawValue {
            drop(request)
        } else if let notice = ModelContextProtocol.Client.Notice(request, in: version) {
            settings.notice(notice)
        }
    }

    private func follow(_ request: JSON_RPC::JSONRPC.Request) {
        do throws(JSON_RPC::JSONRPC.Error) {
            let progress = try ModelContextProtocol.Progress(request, in: version)
            guard case .number(let number) = progress.token else { return }
            waiting[.number(IETF.RFC.`8259`.Number(number))]?.progress?(progress)
        } catch {
            return
        }
    }

    private func drop(_ request: JSON_RPC::JSONRPC.Request) {
        guard let id = request.params?.value["requestId"].flatMap(JSON_RPC::JSONRPC.ID.init) else { return }
        answering.removeValue(forKey: id)?.cancel()
    }
}

extension ModelContextProtocol.Client.Connection {
    private func answer(_ request: JSON_RPC::JSONRPC.Request, _ id: JSON_RPC::JSONRPC.ID) {
        guard version.initializes, end == nil, answering[id] == nil else { return }
        let version = version
        answering[id] = _Concurrency::Task {
            let result = await self.result(of: request, in: version)
            guard !_Concurrency::Task.isCancelled else { return }
            await self.attempt(JSON_RPC::JSONRPC.Response(id: id, result: result).value)
            self.answering[id] = nil
        }
    }

    nonisolated private func result(
        of request: JSON_RPC::JSONRPC.Request,
        in version: ModelContextProtocol.Version
    ) async -> Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error> {
        do throws(JSON_RPC::JSONRPC.Error) {
            let method = ModelContextProtocol.Method(rawValue: request.method)
            if method == .ping { return .success(try ModelContextProtocol.Empty().value(in: version)) }
            if method == .samplingCreateMessage, let sampling = settings.answers.sampling {
                return .success(try await sampling(try .init(request, in: version)).value(in: version))
            }
            if method == .elicitationCreate, let elicitation = settings.answers.elicitation {
                return .success(try await elicitation(try .init(request, in: version)).value(in: version))
            }
            if method == .rootsList, let roots = settings.answers.roots {
                return .success(try ModelContextProtocol.Root.List.Result(roots: try await roots()).value(in: version))
            }
            throw JSON_RPC::JSONRPC.Error(code: .methodNotFound, message: "Method not found")
        } catch {
            return .failure(error)
        }
    }
}
