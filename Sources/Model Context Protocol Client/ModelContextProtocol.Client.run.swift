public import Either
import IETF_RFC_8259
import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    public static func run<Value, Failure: Swift::Error>(
        over transport: ModelContextProtocol.Client.Transport,
        as settings: ModelContextProtocol.Client.Settings,
        clock: some Swift::Clock<Duration> = ContinuousClock(),
        _ body: (ModelContextProtocol.Client) async throws(Failure) -> Value
    ) async throws(Either<ModelContextProtocol.Client.Error, Failure>) -> Value {
        let connection = Connection(transport: transport, settings: settings) { duration in
            do {
                try await clock.sleep(for: duration)
                return true
            } catch {
                return false
            }
        }
        let result: Swift::Result<Value, Either<ModelContextProtocol.Client.Error, Failure>> = await withTaskGroup(of: Void.self) { group in
            group.addTask { await connection.read() }
            let result: Swift::Result<Value, Either<ModelContextProtocol.Client.Error, Failure>>
            do throws(ModelContextProtocol.Client.Error) {
                let client = try await connection.client()
                do throws(Failure) {
                    result = .success(try await body(client))
                } catch {
                    result = .failure(.right(error))
                }
            } catch {
                result = .failure(.left(error))
            }
            await connection.close()
            group.cancelAll()
            return result
        }
        return try result.get()
    }
}

extension ModelContextProtocol.Client.Connection {
    nonisolated func client() async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Client {
        let agreement = try await agreement()
        await agree(on: agreement.version)
        return ModelContextProtocol.Client(
            agreement: agreement,
            info: settings.info,
            answers: settings.answers,
            exchange: { request, options throws(ModelContextProtocol.Client.Error) in try await self.exchange(request, options) },
            notify: { request throws(ModelContextProtocol.Client.Error) in try await self.transport.send(request.value) }
        )
    }

    nonisolated private func agreement() async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Client.Agreement {
        guard let modern = settings.versions.lazy.filter({ !$0.initializes }).max() else { return try await initialize([]) }
        let known: [ModelContextProtocol.Version]
        do throws(ModelContextProtocol.Client.Error) {
            let answer = try await discover(modern)
            if answer.supportedVersions.contains(modern) { return Self.agreement(on: modern, answer) }
            known = answer.supportedVersions
        } catch {
            guard let supported = try Self.known(after: error) else { return try await initialize([]) }
            known = supported
        }
        guard let version = settings.versions.lazy.filter(known.contains).max(), version != modern else { throw .versions(known) }
        guard !version.initializes else { return try await initialize(known) }
        return Self.agreement(on: version, try await discover(version))
    }

    private static func agreement(
        on version: ModelContextProtocol.Version,
        _ answer: ModelContextProtocol.Discover.Result
    ) -> ModelContextProtocol.Client.Agreement {
        ModelContextProtocol.Client.Agreement(
            version: version,
            capabilities: answer.capabilities,
            info: answer.meta?.serverInfo,
            instructions: answer.instructions.map(ModelContextProtocol.Client.Claim.init(untrusted:))
        )
    }

    private static func known(
        after error: ModelContextProtocol.Client.Error
    ) throws(ModelContextProtocol.Client.Error) -> [ModelContextProtocol.Version]? {
        switch error {
        case .refused(let refusal) where refusal.code == .unsupportedProtocolVersion:
            do throws(JSON_RPC::JSONRPC.Error) {
                return try ModelContextProtocol.Version.Unsupported(refusal.data ?? .null, in: .`2026-07-28`).supported
            } catch {
                throw .malformed(error)
            }

        case .refused(let refusal) where refusal.code == .headerMismatch || refusal.code == .missingRequiredClientCapability:
            throw error

        case .refused, .expired, .malformed: return nil
        case .status(let status) where (400..<500).contains(status) && status != 401 && status != 403: return nil
        default: throw error
        }
    }

    nonisolated private func discover(
        _ version: ModelContextProtocol.Version
    ) async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Discover.Result {
        let meta = ModelContextProtocol.Meta(clientInfo: settings.info, clientCapabilities: settings.answers.offered)
        return try await settle(ModelContextProtocol.Discover(meta: meta), in: version, within: .after(settings.probe))
    }

    nonisolated private func initialize(
        _ known: [ModelContextProtocol.Version]
    ) async throws(ModelContextProtocol.Client.Error) -> ModelContextProtocol.Client.Agreement {
        let spoken = settings.versions.filter(\.initializes)
        guard let newest = spoken.lazy.filter(known.contains).max() ?? spoken.max() else { throw .versions(known) }
        await agree(on: newest)
        let answer = try await settle(
            ModelContextProtocol.Initialize(
                protocolVersion: newest,
                capabilities: settings.answers.offered,
                clientInfo: settings.info
            ),
            in: newest,
            within: .standard
        )
        guard spoken.contains(answer.protocolVersion) else { throw .versions([answer.protocolVersion]) }
        await agree(on: answer.protocolVersion)
        let news: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            news = try ModelContextProtocol.Initialized().notification(in: answer.protocolVersion)
        } catch {
            throw .question(error)
        }
        try await transport.send(news.value)
        return ModelContextProtocol.Client.Agreement(
            version: answer.protocolVersion,
            capabilities: answer.capabilities,
            info: answer.serverInfo,
            instructions: answer.instructions.map(ModelContextProtocol.Client.Claim.init(untrusted:))
        )
    }

    nonisolated private func settle<Question: ModelContextProtocol.Request>(
        _ question: Question,
        in version: ModelContextProtocol.Version,
        within limit: ModelContextProtocol.Client.Limit
    ) async throws(ModelContextProtocol.Client.Error) -> Question.Answer {
        let request: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            request = try question.request(id: .number(IETF.RFC.`8259`.Number(0)), in: version)
        } catch {
            throw .question(error)
        }
        let value = try await exchange(request, ModelContextProtocol.Client.Options(limit: limit))
        do throws(JSON_RPC::JSONRPC.Error) {
            return try Question.Answer(value, in: version)
        } catch {
            throw .malformed(error)
        }
    }
}
