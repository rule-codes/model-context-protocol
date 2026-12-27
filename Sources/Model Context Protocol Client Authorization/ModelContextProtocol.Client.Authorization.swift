#if ClientAuthorization
    import Byte
    import HTTP
    import HTTP_Client
    public import IETF_RFC_3986
    public import IETF_RFC_6749
    import IETF_RFC_6750
    import IETF_RFC_9110
    import IETF_RFC_9728
    public import Model_Context_Protocol_Client
    public import OAuth
    public import OAuth_Discovery

    extension ModelContextProtocol.Client {
        public actor Authorization<Store: OAuth.Store.`Protocol`> {
            let endpoint: IETF.RFC.`3986`.URI
            let discovery: OAuth.Discovery
            let redirect: IETF.RFC.`3986`.URI
            let store: Store
            let register: @Sendable (OAuth.Server) async throws(OAuth.Error) -> OAuth.Client
            let open: @Sendable (IETF.RFC.`3986`.URI) async throws(OAuth.Error) -> IETF.RFC.`3986`.URI
            var scope: IETF.RFC.`6749`.Scope?
            var credential: OAuth.Credential<Store>?
            var running: _Concurrency::Task<Swift::Result<OAuth.Credential<Store>, OAuth.Error>, Never>?
            public private(set) var refusal: OAuth.Error?

            public init(
                for endpoint: IETF.RFC.`3986`.URI,
                discovery: OAuth.Discovery,
                redirect: IETF.RFC.`3986`.URI,
                scope: IETF.RFC.`6749`.Scope? = nil,
                in store: Store,
                as register: @escaping @Sendable (OAuth.Server) async throws(OAuth.Error) -> OAuth.Client,
                opening open: @escaping @Sendable (IETF.RFC.`3986`.URI) async throws(OAuth.Error) -> IETF.RFC.`3986`.URI
            ) {
                self.endpoint = endpoint
                self.discovery = discovery
                self.redirect = redirect
                self.scope = scope
                self.store = store
                self.register = register
                self.open = open
            }

            isolated deinit {
                running?.cancel()
            }
        }
    }

    extension ModelContextProtocol.Client.Authorization {
        nonisolated func response(
            to request: IETF.RFC.`9110`.Message.Request<[Byte]>,
            over client: HTTP.Client
        ) async throws(HTTP.Client.Error) -> IETF.RFC.`9110`.Message.Response<HTTP.Client.Body> {
            guard request.target == .resource(endpoint) else { return try await client.stream(request) }
            var credential = await credential
            var response = try await (credential.map { client.authorized(by: $0) } ?? client).stream(request)
            for _ in 0..<2 {
                guard let demand = ModelContextProtocol.Client.Demand(response) else { return response }
                let renewed: OAuth.Credential<Store>
                do throws(OAuth.Error) {
                    renewed = try await self.renewed(insteadOf: credential, for: demand)
                } catch {
                    return response
                }
                credential = renewed
                response = try await client.authorized(by: renewed).stream(request)
            }
            return response
        }

        func renewed(
            insteadOf old: OAuth.Credential<Store>?,
            for demand: ModelContextProtocol.Client.Demand
        ) async throws(OAuth.Error) -> OAuth.Credential<Store> {
            if let credential, credential !== old { return credential }
            let task =
                running
                ?? _Concurrency::Task {
                    let result = await self.outcome(for: demand, isFirst: old == nil)
                    self.settle(result)
                    return result
                }
            running = task
            return try await task.value.get()
        }

        private func settle(_ result: Swift::Result<OAuth.Credential<Store>, OAuth.Error>) {
            running = nil
            switch result {
            case .success(let credential):
                self.credential = credential
                refusal = nil

            case .failure(let error): refusal = error
            }
        }

        private func outcome(
            for demand: ModelContextProtocol.Client.Demand,
            isFirst: Bool
        ) async -> Swift::Result<OAuth.Credential<Store>, OAuth.Error> {
            do throws(OAuth.Error) {
                return .success(try await grant(for: demand, isFirst: isFirst))
            } catch {
                return .failure(error)
            }
        }

        private func grant(
            for demand: ModelContextProtocol.Client.Demand,
            isFirst: Bool
        ) async throws(OAuth.Error) -> OAuth.Credential<Store> {
            let resource = try await discovery.resource(at: endpoint, refused: demand.response)
            guard let issuer = resource.authorizationServers.first else { throw .absent(.server) }
            let server = try await discovery.server(issuer, for: resource)
            let client = try await register(server)
            let credential = OAuth.Credential(refreshedBy: server, as: client, in: store)
            if isFirst, await Self.isHeld(credential) { return credential }
            let asked = try Self.union(scope, demand.scope ?? (scope == nil ? resource.scopes.joined(separator: " ") : ""))
            var generator = SystemRandomNumberGenerator()
            let attempt = try server.attempt(as: client, redirect: redirect, scope: asked, using: &generator)
            let token = try await server.token(for: attempt, answer: try await open(attempt.address), as: client)
            try await credential.replace(with: token)
            widen(to: asked)
            return credential
        }

        private func widen(to scope: IETF.RFC.`6749`.Scope?) { self.scope = scope }

        private static func isHeld(_ credential: OAuth.Credential<Store>) async -> Bool {
            do throws(OAuth.Error) {
                _ = try await credential.token()
                return true
            } catch {
                return false
            }
        }

        private static func union(
            _ held: IETF.RFC.`6749`.Scope?,
            _ wanted: String
        ) throws(OAuth.Error) -> IETF.RFC.`6749`.Scope? {
            do throws(IETF.RFC.`6749`.Error) {
                guard !wanted.isEmpty else { return held }
                let wanted = try IETF.RFC.`6749`.Scope(wanted)
                guard let held else { return wanted }
                return try IETF.RFC.`6749`.Scope(held.tokens + wanted.tokens.filter { !held.contains($0) })
            } catch {
                throw .message(error)
            }
        }
    }
#endif
