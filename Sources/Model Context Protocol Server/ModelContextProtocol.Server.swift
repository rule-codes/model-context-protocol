import IETF_RFC_8259
import JSON
package import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol {
    // UNFROZEN: a server will hold more than tools as the protocol grows (resources, prompts).
    public struct Server: Sendable {
        public var info: ModelContextProtocol.Implementation
        public var instructions: String?
        public var tools: [ModelContextProtocol.Server.Tool]
        public var versions: [ModelContextProtocol.Version]

        public init(
            info: ModelContextProtocol.Implementation,
            instructions: String? = nil,
            tools: [ModelContextProtocol.Server.Tool],
            versions: [ModelContextProtocol.Version] = ModelContextProtocol.Version.all.filter(\.initializes)
        ) {
            self.info = info
            self.instructions = instructions
            self.tools = tools
            self.versions = versions
        }
    }
}

extension ModelContextProtocol.Server {
    public init(
        name: String,
        // swift-linter:disable:next raw concept
        // REASON: MCP Implementation.version is a free string in the protocol (Version.Semantic and Version.Tools refuse what servers may send); ModelContextProtocol.Implementation holds it raw for the same reason.
        version: String,
        instructions: String? = nil,
        tools: [ModelContextProtocol.Server.Tool]
    ) {
        self.init(
            info: ModelContextProtocol.Implementation(name: name, version: version),
            instructions: instructions,
            tools: tools
        )
    }
}

extension ModelContextProtocol.Server {
    public func respond(to line: String) async -> String? {
        switch await outcome(of: line) {
        case .answer(let response), .refusal(let response):
            return Self.line(response)

        case .none:
            return nil
        }
    }

    package func outcome(of line: String) async -> Outcome {
        let message: IETF.RFC.`8259`.Value
        do throws(IETF.RFC.`8259`.Error) {
            message = try JSON.Decode.parse(line)
        } catch {
            return .refusal(
                JSON_RPC::JSONRPC.Response(
                    id: .null,
                    result: .failure(JSON_RPC::JSONRPC.Error(code: .parseError, message: "Parse error"))
                )
            )
        }
        if message.object != nil, message["method"] == nil { return .none }
        let request: JSON_RPC::JSONRPC.Request
        do throws(JSON_RPC::JSONRPC.Error) {
            request = try JSON_RPC::JSONRPC.Request(message)
        } catch {
            return .refusal(JSON_RPC::JSONRPC.Response(id: .null, result: .failure(error)))
        }
        guard let id = request.id else { return .none }
        let result: Swift::Result<IETF.RFC.`8259`.Value, JSON_RPC::JSONRPC.Error>
        do throws(JSON_RPC::JSONRPC.Error) {
            result = .success(try await answer(request))
        } catch {
            result = .failure(error)
        }
        return .answer(JSON_RPC::JSONRPC.Response(id: id, result: result))
    }

    func answer(_ request: JSON_RPC::JSONRPC.Request) async throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        let version = ModelContextProtocol.Version.`2025-11-25`
        let parameters = request.params?.value ?? .object(IETF.RFC.`8259`.Object())
        switch ModelContextProtocol.Method(rawValue: request.method) {
        case .initialize:
            let requested = try ModelContextProtocol.Initialize(parameters, in: version).protocolVersion
            guard let newest = versions.max() else {
                throw JSON_RPC::JSONRPC.Error(code: .internalError, message: "Server supports no protocol version")
            }
            let agreed = versions.contains(requested) ? requested : newest
            return try ModelContextProtocol.Initialize.Result(
                protocolVersion: agreed,
                capabilities: ModelContextProtocol.Capabilities.Server(
                    tools: ModelContextProtocol.Capabilities.Tools(listChanged: false)
                ),
                serverInfo: info,
                instructions: instructions
            ).value(in: agreed)

        case .ping:
            return .object(IETF.RFC.`8259`.Object())

        case .toolsList:
            return try ModelContextProtocol.Tool.List.Result(tools: tools.map(\.definition)).value(in: version)

        case .toolsCall:
            let call = try ModelContextProtocol.Tool.Call(parameters, in: version)
            guard let tool = tools.first(where: { $0.definition.name == call.name }) else {
                throw JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "Unknown tool: \(call.name)")
            }
            let arguments = call.arguments ?? IETF.RFC.`8259`.Object()
            return try await tool.call(JSON(.object(arguments))).value(in: version)

        default:
            throw JSON_RPC::JSONRPC.Error(code: .methodNotFound, message: "Method not found")
        }
    }

    package static func line(_ response: JSON_RPC::JSONRPC.Response) -> String {
        JSON(response.value).serialize()
    }
}
