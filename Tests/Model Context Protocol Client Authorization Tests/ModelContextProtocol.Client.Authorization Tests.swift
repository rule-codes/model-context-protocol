#if ClientAuthorization && ClientHTTP
    import Byte
    import Clock_Concurrency
    import Domain_Name_System
    import Either
    import HTTP
    import HTTP_Client
    import HTTP_Client_Public
    import IETF_RFC_1035
    import IETF_RFC_3986
    import IETF_RFC_6749
    import IETF_RFC_6750
    import IETF_RFC_9110
    import IP_Address
    import JSON
    import Model_Context_Protocol_Client
    @testable import Model_Context_Protocol_Client_Authorization
    import Model_Context_Protocol_Client_HTTP
    import OAuth
    import OAuth_Discovery
    import Testing
    import Time

    typealias MCP = ModelContextProtocol
    typealias Request = IETF.RFC.`9110`.Message.Request<[Byte]>
    typealias Response = IETF.RFC.`9110`.Message.Response<[Byte]>

    struct Names: DNS.Resolver.`Protocol` {
        struct Unknown: Swift.Error {}

        func resolve(_ query: DNS.Query) async throws(Unknown) -> [IP.Address] {
            [.v4(.init(Byte(bitPattern: 93), Byte(bitPattern: 184), Byte(bitPattern: 215), Byte(bitPattern: 14)))]
        }
    }

    final class World: Sendable {
        static let api = "https://api.example.com/mcp"
        static let auth = "https://auth.example.com"

        private let requests = Log<Request>()
        private let addresses = Log<IETF.RFC.`3986`.URI>()
        private let challenge: String
        private let servers: String

        init(demanding challenge: String = #"Bearer scope="read""#, servers: String = #"["https://auth.example.com"]"#) {
            self.challenge = challenge
            self.servers = servers
        }

        var heard: [Request] { requests.all }

        var opened: [IETF.RFC.`3986`.URI] { addresses.all }

        var tokenBodies: [String] { heard.filter { $0.target.reference == Self.auth + "/token" }.map { Self.text($0.content) } }

        static func text(_ bytes: [Byte]?) -> String { String(decoding: (bytes ?? []).map(\.bitPattern), as: UTF8.self) }

        static func document(_ text: String, status: IETF.RFC.`9110`.Status = .ok, challenge: String? = nil) -> Response {
            var headers: IETF.RFC.`9110`.Message.Headers = [.init(name: .contentType, value: .init(unchecked: "application/json"))]
            if let challenge { headers.append(.init(name: .wwwAuthenticate, value: .init(unchecked: challenge))) }
            return Response(status: status, headers: headers, content: [Byte](utf8: text))
        }

        static func bearer(_ request: Request) -> String? { request.headers[.authorization].first?.text }

        func answer(_ request: Request) -> Response {
            requests.append(request)
            switch request.target.reference ?? "" {
            case "https://api.example.com/.well-known/oauth-protected-resource/mcp":
                return Self.document(#"{"resource":"\#(Self.api)","authorization_servers":\#(servers),"scopes_supported":["all"]}"#)

            case Self.auth + "/.well-known/oauth-authorization-server":
                return Self.document(
                    #"{"issuer":"\#(Self.auth)","token_endpoint":"\#(Self.auth)/token","authorization_endpoint":"\#(Self.auth)/authorize","response_types_supported":["code"],"code_challenge_methods_supported":["S256"]}"#
                )

            case Self.auth + "/token":
                let scope = opened.count > 1 ? "wide" : "narrow"
                return Self.document(#"{"access_token":"\#(scope)","token_type":"bearer","expires_in":3600}"#)

            case Self.api: return serve(request)
            default: return Response(status: .notFound)
            }
        }

        private func serve(_ request: Request) -> Response {
            guard let bearer = Self.bearer(request), ["Bearer narrow", "Bearer wide", "Bearer stored"].contains(bearer) else {
                return Self.document("", status: .unauthorized, challenge: challenge)
            }
            guard request.method == .post else { return Response(status: .methodNotAllowed) }
            let message: JSON
            do { message = try JSON.parse(Self.text(request.content)) } catch { return Response(status: .badRequest) }
            if String(message.method) == "tools/call", bearer != "Bearer wide" {
                return Self.document("", status: .forbidden, challenge: #"Bearer error="insufficient_scope", scope="write""#)
            }
            let result =
                switch String(message.method) {
                case "server/discover":
                    #"{"resultType":"complete","supportedVersions":["2026-07-28"],"capabilities":{"tools":{}},"ttlMs":0,"cacheScope":"private"}"#

                case "tools/list": #"{"resultType":"complete","tools":[],"ttlMs":0,"cacheScope":"private"}"#
                default: #"{"resultType":"complete","content":[]}"#
                }
            return Self.document(#"{"jsonrpc":"2.0","id":\#(message.id.serialize()),"result":\#(result)}"#)
        }

        var client: HTTP.Client { HTTP.Client.answered { request in self.answer(request) } }

        func authorization(
            _ store: OAuth.Store.Memory = OAuth.Store.Memory(),
            refusing refusal: OAuth.Error? = nil
        ) throws -> MCP.Client.Authorization<OAuth.Store.Memory> {
            let site = client
            let app = OAuth.Client(try .init("app"))
            return MCP.Client.Authorization(
                for: try .init(Self.api),
                discovery: OAuth.Discovery(
                    over: HTTP.Client.Public(connect: { _ in site }, resolver: Names(), redirects: 0, size: 65536, media: []),
                    wall: Clock.Wall(fixed: Time.Instant(secondsSinceUnixEpoch: 0))
                ),
                redirect: try .init("http://127.0.0.1:8080/back"),
                in: store,
                as: { _ throws(OAuth.Error) in app },
                opening: { address throws(OAuth.Error) in
                    self.addresses.append(address)
                    if let refusal { throw refusal }
                    let state = address.value.split(separator: "&").first { $0.hasPrefix("state=") || $0.contains("?state=") }
                    let value = state.map { $0.split(separator: "=").last.map(String.init) ?? "" } ?? ""
                    do throws(IETF.RFC.`3986`.Error) {
                        return try IETF.RFC.`3986`.URI("http://127.0.0.1:8080/back?code=c&state=\(value)")
                    } catch {
                        throw .malformed
                    }
                }
            )
        }
    }

    @Suite
    struct `ModelContextProtocol.Client.Authorization Tests` {
        static func run<Value>(
            _ client: HTTP.Client,
            _ body: (MCP.Client) async throws(MCP.Client.Error) -> Value
        ) async throws -> Value {
            let endpoint = try IETF.RFC.`3986`.URI(World.api)
            let settings = MCP.Client.Settings(info: .init(name: "test", version: "1"))
            do throws(Either<MCP.Client.Error, MCP.Client.Error>) {
                return try await MCP.Client.run(over: .http(endpoint, over: client), as: settings, body)
            } catch {
                switch error {
                case .left(let error), .right(let error): throw error
                }
            }
        }

        static func token(_ access: String) throws -> OAuth.Token {
            OAuth.Token(access: OAuth.Hidden(try .init(token: access)), issued: Time.Instant(secondsSinceUnixEpoch: 0))
        }

        @Test
        func `a 401 leads to a token, and the request is made again with it`() async throws {
            let world = World()
            let client = world.client.authorized(by: try world.authorization())
            #expect(try await Self.run(client) { client throws(MCP.Client.Error) in try await client.tools() }.isEmpty)
            #expect(world.opened.count == 1)
            let address = try #require(world.opened.first).value
            #expect(address.hasPrefix(World.auth + "/authorize?"))
            #expect(address.contains("scope=read") && address.contains("code_challenge_method=S256") && address.contains("resource="))
            #expect(world.tokenBodies.count == 1)
            #expect(world.tokenBodies.allSatisfy { $0.contains("resource=") && $0.contains("code_verifier=") })
            let calls = world.heard.filter { $0.target.reference == World.api }
            #expect(calls.map(World.bearer) == [nil, "Bearer narrow", "Bearer narrow"])
        }

        @Test
        func `a token that was kept is used without asking the user`() async throws {
            let world = World()
            let client = world.client.authorized(by: try world.authorization(OAuth.Store.Memory(try Self.token("stored"))))
            _ = try await Self.run(client) { client throws(MCP.Client.Error) in try await client.tools() }
            #expect(world.opened.isEmpty)
        }

        @Test
        func `a kept token that the server refuses is replaced`() async throws {
            let world = World()
            let client = world.client.authorized(by: try world.authorization(OAuth.Store.Memory(try Self.token("old"))))
            _ = try await Self.run(client) { client throws(MCP.Client.Error) in try await client.tools() }
            #expect(world.opened.count == 1)
        }

        @Test
        func `a call that needs more asks for what was held and what is wanted`() async throws {
            let world = World()
            let client = world.client.authorized(by: try world.authorization())
            let result = try await Self.run(client) { client throws(MCP.Client.Error) in try await client.call(MCP.Tool.Call(name: "write")) }
            #expect(result.content.isEmpty)
            #expect(world.opened.count == 2)
            let last = try #require(world.opened.last).value
            #expect(last.contains("scope=read+write") || last.contains("scope=read%20write"))
        }

        @Test
        func `a user who says no leaves the refusal, and its reason`() async throws {
            let world = World()
            let authorization = try world.authorization(refusing: .interrupted)
            await #expect(throws: MCP.Client.Error.status(401)) {
                try await Self.run(world.client.authorized(by: authorization)) { client throws(MCP.Client.Error) in try await client.tools() }
            }
            #expect(await authorization.refusal == .interrupted)
            #expect(world.opened.count == 1)
        }

        @Test
        func `twenty requests that are refused at once ask the user once`() async throws {
            let world = World()
            let client = world.client.authorized(by: try world.authorization())
            let request = Request(method: .get, target: .resource(try .init(World.api)))
            await withTaskGroup(of: IETF.RFC.`9110`.Status?.self) { group in
                for _ in 0..<20 {
                    group.addTask {
                        do throws(HTTP.Client.Error) { return try await client.send(request).status } catch { return nil }
                    }
                }
                for await status in group { #expect(status == .methodNotAllowed) }
            }
            #expect(world.opened.count == 1)
        }

        static func refusal(_ world: World) async throws -> OAuth.Error? {
            let authorization = try world.authorization()
            await #expect(throws: MCP.Client.Error.status(401)) {
                try await run(world.client.authorized(by: authorization)) { client throws(MCP.Client.Error) in try await client.tools() }
            }
            #expect(world.opened.isEmpty)
            return await authorization.refusal
        }

        @Test
        func `a resource without a server of tokens, or with a scope that is none, is refused before the user is asked`() async throws {
            #expect(try await Self.refusal(World(servers: "[]")) == .absent(.server))
            guard case .message = try await Self.refusal(World(demanding: #"Bearer scope="é""#)) else {
                Issue.record("a scope outside ASCII was asked for")
                return
            }
        }

        @Test(arguments: ["Bearer", "Basic realm=x"])
        func `where the refusal names no scope, all that the resource has is asked for`(challenge: String) async throws {
            let world = World(demanding: challenge)
            _ = try await Self.run(world.client.authorized(by: try world.authorization())) { client throws(MCP.Client.Error) in try await client.tools() }
            #expect(try #require(world.opened.first).value.contains("scope=all"))
        }

        @Test
        func `a server that refuses every token is asked three times`() async throws {
            let world = World()
            let requests = Log<Request>()
            let site = HTTP.Client.answered { request in
                guard request.target.reference == World.api else { return world.answer(request) }
                requests.append(request)
                return World.document("", status: .unauthorized, challenge: "Bearer")
            }
            let endpoint = Request(method: .get, target: .resource(try .init(World.api)))
            #expect(try await site.authorized(by: try world.authorization()).send(endpoint).status == .unauthorized)
            #expect(requests.all.count == 3)
        }

        @Test
        func `who comes with an older token gets the one that replaced it`() async throws {
            let world = World()
            let authorization = try world.authorization()
            let demand = MCP.Client.Demand(response: Response(status: .unauthorized), scope: "read")
            let first = try await authorization.renewed(insteadOf: nil, for: demand)
            let second = try await authorization.renewed(insteadOf: nil, for: demand)
            #expect(first === second)
            #expect(world.opened.count == 1)
            _ = try await authorization.renewed(insteadOf: first, for: MCP.Client.Demand(response: Response(status: .unauthorized), scope: ""))
            #expect(try #require(world.opened.last).value.contains("scope=read"))
        }

        @Test(arguments: [true, false])
        func `an address of another host is reached without the token`(isOriginFirst: Bool) async throws {
            let world = World()
            let origin = try IETF.RFC.`3986`.URI(World.api)
            let authorization = try world.authorization()
            let client =
                isOriginFirst
                ? world.client.origin(origin).authorized(by: authorization)
                : world.client.authorized(by: authorization).origin(origin)
            let elsewhere = try IETF.RFC.`3986`.URI("https://elsewhere.example.com/a")
            _ = try await client.reaching(elsewhere).send(Request(method: .get, target: .resource(elsewhere)))
            #expect(world.heard.map(\.target.reference) == [elsewhere.value])
            #expect(world.heard.last.flatMap(World.bearer) == nil)
        }

        @Test
        func `the token goes to no other address`() async throws {
            let world = World()
            let client = world.client.authorized(by: try world.authorization())
            _ = try await Self.run(client) { client throws(MCP.Client.Error) in try await client.tools() }
            _ = try await client.send(Request(method: .get, target: .resource(try .init("https://api.example.com/other"))))
            #expect(world.heard.last.flatMap(World.bearer) == nil)
        }
    }
#endif
