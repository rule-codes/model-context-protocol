import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol
import Testing

@Suite
struct `ModelContextProtocol Tests` {

    typealias MCP = ModelContextProtocol

    @Test
    func `the newest revision comes first`() {
        #expect(MCP.Version.all.first == "2026-07-28")
        #expect(MCP.Version.all.map(\.rawValue) == MCP.Version.all.map(\.rawValue).sorted(by: >))
    }

    @Test
    func `a later version is greater`() {
        #expect(MCP.Version("2024-11-05") < "2025-11-25")
        #expect(MCP.Version.all.max() == "2026-07-28")
        #expect(MCP.Version.all.filter(\.initializes).max() == "2025-11-25")
    }

    @Test
    func `initialize reads the version and client`() throws {
        let initialize = try MCP.Initialize(
            ["protocolVersion": "2025-06-18", "capabilities": [:], "clientInfo": ["name": "c", "version": "1"]],
            in: "2025-06-18"
        )
        #expect(initialize.protocolVersion == "2025-06-18")
        #expect(initialize.clientInfo == MCP.Implementation(name: "c", version: "1"))
    }

    @Test
    func `initialize without a version is invalid params`() {
        #expect(throws: JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "missing protocolVersion")) {
            try MCP.Initialize(["capabilities": [:]], in: "2025-11-25")
        }
    }

    @Test
    func `the initialize result names the server and its capabilities`() throws {
        let result = MCP.Initialize.Result(
            protocolVersion: "2025-11-25",
            capabilities: MCP.Capabilities.Server(tools: MCP.Capabilities.Tools(listChanged: false)),
            serverInfo: MCP.Implementation(name: "s", version: "1"),
            instructions: "Be kind."
        )
        #expect(
            try result.value(in: "2025-11-25") == [
                "protocolVersion": "2025-11-25",
                "capabilities": ["tools": ["listChanged": false]],
                "serverInfo": ["name": "s", "version": "1"],
                "instructions": "Be kind.",
            ]
        )
    }

    @Test
    func `a tool lists its schema and annotations`() throws {
        let tool = MCP.Tool(
            name: "echo",
            description: "Echoes.",
            inputSchema: ["type": "object"],
            annotations: MCP.Tool.Annotations(readOnlyHint: true)
        )
        #expect(
            try MCP.Tool.List.Result(tools: [tool]).value(in: "2025-11-25") == [
                "tools": [
                    [
                        "name": "echo", "description": "Echoes.", "inputSchema": ["type": "object"],
                        "annotations": ["readOnlyHint": true],
                    ]
                ]
            ]
        )
    }

    @Test
    func `a call reads the tool name and may have no arguments`() throws {
        let call = try MCP.Tool.Call(["name": "echo"], in: "2025-11-25")
        #expect(call.name == "echo")
        #expect(call.arguments == nil)
        #expect(
            try MCP.Tool.Call(["name": "echo", "arguments": ["text": "hi"]], in: "2025-11-25").arguments?["text"]
                == "hi"
        )
    }

    @Test
    func `a call without a name is invalid params`() {
        #expect(throws: JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "missing name")) {
            try MCP.Tool.Call([:], in: "2025-11-25")
        }
    }

    @Test
    func `a call result carries content, structured content and the error flag`() throws {
        let result = MCP.Tool.Call.Result(
            content: [.text(MCP.Content.Text("hi"))],
            structuredContent: ["said": "hi"],
            isError: true
        )
        #expect(
            try result.value(in: "2025-11-25") == [
                "content": [["type": "text", "text": "hi"]], "structuredContent": ["said": "hi"],
                "isError": true,
            ]
        )
    }
}
