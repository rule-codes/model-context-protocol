import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol
import Testing

@Suite
struct `ModelContextProtocol Tests` {

    @Test
    func `the newest revision comes first`() {
        #expect(ModelContextProtocol.Version.all.first == "2025-11-25")
        #expect(ModelContextProtocol.Version.all.map(\.rawValue) == ModelContextProtocol.Version.all.map(\.rawValue).sorted(by: >))
    }

    @Test
    func `a later version is greater`() {
        #expect(ModelContextProtocol.Version("2024-11-05") < "2025-11-25")
        #expect(ModelContextProtocol.Version.all.max() == "2025-11-25")
    }

    @Test
    func `methods carry the specified names`() {
        #expect(
            [ModelContextProtocol.Method.initialize, .initialized, .ping, .toolsList, .toolsCall].map(\.rawValue)
                == ["initialize", "notifications/initialized", "ping", "tools/list", "tools/call"]
        )
    }

    @Test
    func `initialize parameters read the version and client`() throws {
        let parameters = try ModelContextProtocol.Initialize.Parameters([
            "protocolVersion": "2025-06-18", "capabilities": [:],
            "clientInfo": ["name": "c", "version": "1"],
        ])
        #expect(parameters.protocolVersion == "2025-06-18")
        #expect(parameters.clientInfo == ModelContextProtocol.Implementation(name: "c", version: "1"))
    }

    @Test
    func `initialize without a version is invalid params`() {
        #expect(throws: JSON_RPC::JSON_RPC.Error(code: .invalidParams, message: "missing protocolVersion")) {
            try ModelContextProtocol.Initialize.Parameters(["capabilities": [:]])
        }
    }

    @Test
    func `the initialize result names the server and its capabilities`() {
        let result = ModelContextProtocol.Initialize.Result(
            protocolVersion: "2025-11-25",
            capabilities: ModelContextProtocol.Capabilities(tools: ModelContextProtocol.Capabilities.Tools()),
            serverInfo: ModelContextProtocol.Implementation(name: "s", version: "1"),
            instructions: "Be kind."
        )
        #expect(
            result.value == [
                "protocolVersion": "2025-11-25",
                "capabilities": ["tools": ["listChanged": false]],
                "serverInfo": ["name": "s", "version": "1"],
                "instructions": "Be kind.",
            ]
        )
    }

    @Test
    func `a tool lists its schema and annotations`() {
        let tool = ModelContextProtocol.Tool(
            name: "echo",
            description: "Echoes.",
            inputSchema: ["type": "object"],
            annotations: ModelContextProtocol.Tool.Annotations(readOnlyHint: true)
        )
        #expect(
            ModelContextProtocol.Tool.List.Result(tools: [tool]).value == [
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
    func `a call reads the tool name and defaults to no arguments`() throws {
        let call = try ModelContextProtocol.Tool.Call(["name": "echo"])
        #expect(call.name == "echo")
        #expect(call.arguments.isEmpty)
        #expect(
            try ModelContextProtocol.Tool.Call(["name": "echo", "arguments": ["text": "hi"]]).arguments["text"]
                == "hi"
        )
    }

    @Test
    func `a call without a name is invalid params`() {
        #expect(throws: JSON_RPC::JSON_RPC.Error(code: .invalidParams, message: "missing tool name")) {
            try ModelContextProtocol.Tool.Call(nil)
        }
    }

    @Test
    func `a call result carries content, structured content and the error flag`() {
        let result = ModelContextProtocol.Tool.Call.Result(
            content: [.text("hi")],
            structuredContent: ["said": "hi"],
            isError: true
        )
        #expect(
            result.value == [
                "content": [["type": "text", "text": "hi"]], "structuredContent": ["said": "hi"],
                "isError": true,
            ]
        )
    }
}
