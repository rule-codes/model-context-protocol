#if ClientProcess && !os(Windows)
    import Either
    import IETF_RFC_8259
    import Model_Context_Protocol_Client
    import Model_Context_Protocol_Client_Process
    import Process
    import Testing

    typealias MCP = ModelContextProtocol

    @Suite
    struct `ModelContextProtocol.Client.Transport.process Tests` {
        static let script = #"""
            answer() { printf '{"jsonrpc":"2.0","id":%s,%s}\n' "$id" "$1"; }
            echo 'this line is no message'
            while IFS= read -r line; do
              id=$(printf '%s' "$line" | sed -n 's/.*"id":\([0-9]*\).*/\1/p')
              case "$line" in
                *server/discover*) answer '"error":{"code":-32601,"message":"no"}';;
                *'"method":"initialize"'*) answer '"result":{"protocolVersion":"2025-06-18","capabilities":{"tools":{}},"serverInfo":{"name":"sh","version":"1"}}';;
                *'"name":"end"'*) exit 3;;
                *'"name":"size"'*) answer "\"result\":{\"content\":[{\"type\":\"text\",\"text\":\"${#line}$(head -c 300000 /dev/zero | tr '\0' a)\"}]}";;
                *tools/list*) answer '"result":{"tools":[{"name":"end","inputSchema":{"type":"object"}}]}';;
              esac
            done
            """#

        static func run<Value>(
            _ script: String = script,
            executable: String = "/bin/sh",
            grace: Duration = .seconds(5),
            _ body: (MCP.Client) async throws(MCP.Client.Error) -> Value
        ) async throws(MCP.Client.Error) -> Value {
            let configuration = Process.Spawn.Configuration(executable: executable, arguments: ["-c", script], stderr: .null, grace: grace)
            do throws(Either<MCP.Client.Error, MCP.Client.Error>) {
                return try await MCP.Client.run(
                    over: .process(configuration),
                    as: MCP.Client.Settings(info: .init(name: "test", version: "1")),
                    body
                )
            } catch {
                switch error {
                case .left(let error), .right(let error): throw error
                }
            }
        }

        @Test
        func `a program is spoken to over its standard streams`() async throws {
            try await Self.run { client throws(MCP.Client.Error) in
                #expect(client.agreement.info?.name == "sh")
                #expect(client.agreement.version == .`2025-06-18`)
                #expect(try await client.tools().map(\.name) == ["end"])
            }
        }

        @Test
        func `messages larger than a pipe holds go both ways`() async throws {
            let result = try await Self.run { client throws(MCP.Client.Error) in
                let text = String(repeating: "b", count: 300_000)
                return try await client.call(MCP.Tool.Call(name: "size", arguments: ["text": .string(text)]))
            }
            guard case .text(let text) = try #require(result.content.first) else { throw MCP.Client.Error.ended }
            #expect(text.text.count > 300_000)
            #expect(Int(text.text.prefix { $0 != "a" }) ?? 0 > 300_000)
        }

        @Test
        func `a program that ends in the middle fails the call`() async throws {
            try await Self.run { client throws(MCP.Client.Error) in
                await #expect(throws: MCP.Client.Error.ended) { try await client.call(MCP.Tool.Call(name: "end")) }
                await #expect(throws: MCP.Client.Error.ended) { try await client.tools() }
            }
        }

        @Test
        func `a program that stays after its input closed is ended`() async throws {
            let script = "trap '' TERM\n" + Self.script + "\nwhile :; do sleep 0.05; done"
            let count = try await Self.run(script, grace: .milliseconds(200)) { client throws(MCP.Client.Error) in try await client.tools().count }
            #expect(count == 1)
        }

        @Test
        func `a program that does not exist is told`() async throws {
            await #expect(throws: MCP.Client.Error.unreachable) {
                try await Self.run(executable: "/no/such/program") { _ throws(MCP.Client.Error) in }
            }
        }
    }
#endif
