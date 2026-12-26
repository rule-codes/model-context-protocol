import IETF_RFC_8259
import JSON
import JSON_RPC
import Model_Context_Protocol
import Testing

@Suite
struct `ModelContextProtocol.Representable Tests` {

    @Test(arguments: [
        #"{"uri":"not a uri","name":"a"}"#,
        #"{"uri":"note://one","name":"a","mimeType":"plain"}"#,
        #"{"uri":"note://one","name":"a","annotations":{"lastModified":"yesterday"}}"#,
    ])
    func `a resource with a value that is not of its type is refused`(text: String) throws {
        let value = Specification.Value(try JSON.parse(text))
        #expect(throws: JSONRPC.Error.self) { try ModelContextProtocol.Resource(value, in: "2025-11-25") }
    }

    @Test
    func `a resource is written with the values it was read with`() throws {
        let text = #"{"uri":"note://one","name":"a","mimeType":"text/plain","annotations":{"lastModified":"2025-01-12T15:00:58Z"}}"#
        let value = Specification.Value(try JSON.parse(text))
        let resource = try ModelContextProtocol.Resource(value, in: "2025-11-25")
        #expect(try resource.value(in: "2025-11-25") == value)
    }

    @Test
    func `an icon is written with the theme it was read with`() throws {
        let text = #"{"src":"https://example.com/a.png","mimeType":"image/png","sizes":["48x48"],"theme":"dark"}"#
        let value = Specification.Value(try JSON.parse(text))
        let icon = try ModelContextProtocol.Icon(value, in: "2025-11-25")
        #expect(icon.theme == .dark)
        #expect(try icon.value(in: "2025-11-25") == value)
        let other = Specification.Value(try JSON.parse(text.replacing("dark", with: "dim")))
        #expect(throws: JSONRPC.Error.self) { try ModelContextProtocol.Icon(other, in: "2025-11-25") }
    }

    @Test
    func `a choice keeps the names of its values`() throws {
        let value = Specification.Value(try JSON.parse(#"{"type":"string","enum":["r","g"],"enumNames":["Red","Green"],"default":"g"}"#))
        let property = try ModelContextProtocol.Elicitation.Property(value, in: "2025-11-25")
        #expect(property.kind == .choice(.named(["r", "g"], names: ["Red", "Green"]), default: "g"))
        #expect(try property.value(in: "2025-11-25") == value)
    }

    @Test
    func `the links a server wants opened first are read and written`() throws {
        let text = #"{"elicitations":[{"message":"Sign in","mode":"url","url":"https://example.com/in","elicitationId":"1"}]}"#
        let value = Specification.Value(try JSON.parse(text))
        let required = try ModelContextProtocol.Elicitation.Required(value, in: "2025-11-25")
        #expect(required.elicitations.map(\.message) == ["Sign in"])
        #expect(try required.value(in: "2025-11-25") == value)
        #expect(throws: JSONRPC.Error.self) { try required.value(in: "2025-06-18") }
    }

    @Test
    func `a request for a sample says which context it wants`() throws {
        let text = #"{"messages":[{"role":"user","content":{"type":"text","text":"Hi"}}],"includeContext":"thisServer","maxTokens":10}"#
        let value = Specification.Value(try JSON.parse(text))
        let create = try ModelContextProtocol.Sampling.CreateMessage(value, in: "2025-06-18")
        #expect(create.includeContext == .thisServer)
        #expect(try create.value(in: "2025-06-18") == value)
    }

    @Test
    func `a negative token limit is refused`() throws {
        let value = Specification.Value(try JSON.parse(#"{"messages":[],"maxTokens":-1}"#))
        #expect(throws: JSONRPC.Error.self) { try ModelContextProtocol.Sampling.CreateMessage(value, in: "2025-06-18") }
    }

    @Test
    func `what is told of a task carries the marks of the task`() throws {
        let text = #"{"taskId":"1","status":"working","createdAt":"2025-11-25T10:30:00Z","lastUpdatedAt":"2025-11-25T10:30:00Z","ttl":60000}"#
        var changed = try ModelContextProtocol.Task.Changed(Specification.Value(try JSON.parse(text)), in: "2025-11-25")
        #expect(changed.meta == nil)
        var meta = ModelContextProtocol.Meta()
        meta.relatedTaskID = "1"
        changed.meta = meta
        #expect(changed.task.meta == meta)
        #expect(changed.meta == meta)
    }

    @Test
    func `a request without an id and a notification with one are refused`() {
        let invalid = JSONRPC.Error(code: .invalidRequest, message: "Invalid Request")
        #expect(throws: invalid) { try ModelContextProtocol.Ping().request(id: .null, in: "2025-11-25") }
        #expect(throws: invalid) { try ModelContextProtocol.Ping(JSONRPC.Request(method: "ping", params: nil, id: nil), in: "2025-11-25") }
    }
}
