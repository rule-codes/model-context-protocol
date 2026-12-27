import IETF_RFC_3339
import IETF_RFC_3986
import IETF_RFC_6838
import IETF_RFC_8259
import JSON
import JSON_RPC
import Testing

@testable import Model_Context_Protocol

@Suite
struct `ModelContextProtocol.Reader Tests` {
    typealias MCP = ModelContextProtocol
    typealias Value = IETF.RFC.`8259`.Value

    static func refusal<T>(_ body: () throws -> T) -> String? {
        do throws(any Swift.Error) {
            _ = try body()
            return nil
        } catch {
            return (error as? JSONRPC.Error)?.message
        }
    }

    static func refusal<T: MCP.Representable>(of text: String, as _: T.Type, in version: MCP.Version) throws -> String? {
        let value = Value(try JSON.parse(text))
        return refusal { try T(value, in: version) }
    }

    static func trip<T: MCP.Representable>(_ text: String, _: T.Type, in version: MCP.Version) throws -> Bool {
        let value = Value(try JSON.parse(text))
        return Specification.same(try T(value, in: version).value(in: version), value)
    }
}

extension `ModelContextProtocol.Reader Tests` {
    @Test
    func `a member that is missing or of another type is named in the refusal`() throws {
        #expect(try Self.refusal(of: #""echo""#, as: MCP.Tool.Call.self, in: "2025-11-25") == "expected an object")
        #expect(try Self.refusal(of: #"{"name":"a"}"#, as: MCP.Resource.self, in: "2025-11-25") == "missing uri")
        #expect(try Self.refusal(of: #"{"data":"AA=="}"#, as: MCP.Content.Media.self, in: "2025-11-25") == "missing mimeType")
        #expect(try Self.refusal(of: #"{"taskId":"1","status":"working"}"#, as: MCP.Task.self, in: "2025-11-25") == "missing createdAt")
        #expect(try Self.refusal(of: "{}", as: MCP.Tool.List.Result.self, in: "2025-11-25") == "missing tools")
        #expect(try Self.refusal(of: #"{"src":"https://a.b/c","sizes":"48x48"}"#, as: MCP.Icon.self, in: "2025-11-25") == "invalid sizes")
        #expect(try Self.refusal(of: #"{"src":"https://a.b/c","sizes":["48x48",1]}"#, as: MCP.Icon.self, in: "2025-11-25") == "invalid sizes")
        #expect(try Self.refusal(of: #"{"name":"a","inputSchema":1}"#, as: MCP.Tool.self, in: "2025-11-25") == "invalid inputSchema")
        #expect(try Self.refusal(of: #"{"name":"a","inputSchema":{},"outputSchema":1}"#, as: MCP.Tool.self, in: "2025-11-25") == "invalid outputSchema")
        #expect(try Self.refusal(of: "1", as: MCP.Version.self, in: "2025-11-25") == "expected a revision")
        #expect(try Self.refusal(of: #"{"audience":["user","robot"]}"#, as: MCP.Annotations.self, in: "2025-11-25") == "invalid audience")
        let task = #"{"taskId":"1","status":"working","createdAt":"2025-11-25T10:30:00Z","lastUpdatedAt":"2025-11-25T10:30:00Z","ttl":"soon"}"#
        #expect(try Self.refusal(of: task, as: MCP.Task.self, in: "2025-11-25") == "invalid ttl")
        let marked = #"{"io.modelcontextprotocol/related-task":{}}"#
        #expect(try Self.refusal(of: marked, as: MCP.Meta.self, in: "2025-11-25") == "missing taskId")
        #expect(try Self.refusal(of: marked, as: MCP.Meta.self, in: "2025-06-18") == nil)
    }

    @Test
    func `a kind the protocol does not know is refused`() throws {
        #expect(try Self.refusal(of: #"{"type":"ref/tool"}"#, as: MCP.Completion.Reference.self, in: "2025-11-25") == "unknown reference type")
        #expect(try Self.refusal(of: #"{"type":"video"}"#, as: MCP.Content.self, in: "2025-11-25") == "unknown content type video")
        #expect(try Self.refusal(of: #"{"type":"resource"}"#, as: MCP.Sampling.Block.self, in: "2025-11-25") == "unknown content type")
        #expect(try Self.refusal(of: #"{"message":"m","mode":"tv"}"#, as: MCP.Elicitation.Create.self, in: "2025-11-25") == "unknown mode")
        #expect(try Self.refusal(of: #"{"type":"date"}"#, as: MCP.Elicitation.Property.self, in: "2025-11-25") == "unknown property type")
        #expect(try Self.refusal(of: #"{"method":"ping"}"#, as: MCP.Input.Request.self, in: "2026-07-28") == "unknown input request")
        #expect(try Self.refusal(of: #"{"resultType":"partial","tools":[]}"#, as: MCP.Tool.List.Result.self, in: "2026-07-28") == "result type is not complete")
    }

    @Test
    func `a form without its parts is refused`() throws {
        #expect(try Self.refusal(of: #"{"type":"object"}"#, as: MCP.Elicitation.Schema.self, in: "2025-11-25") == "missing properties")
        #expect(try Self.refusal(of: #"{"type":"list","properties":{}}"#, as: MCP.Elicitation.Schema.self, in: "2025-11-25") == "type is not object")
        #expect(try Self.refusal(of: #"{"type":"string","oneOf":1}"#, as: MCP.Elicitation.Property.self, in: "2025-11-25") == "invalid options")
        #expect(try Self.refusal(of: #"{"type":"array","items":{"type":"string"}}"#, as: MCP.Elicitation.Property.self, in: "2025-11-25") == "missing enum")
        let several = MCP.Elicitation.Property(kind: .choices(.named(["r"], names: ["Red"])))
        #expect(Self.refusal { try several.value(in: "2025-11-25") } == "a choice of several has no enumNames")
        let link = MCP.Elicitation.Create(message: "m", mode: .url("https://a.b", elicitationID: nil))
        #expect(Self.refusal { try link.value(in: "2025-11-25") } == "missing elicitationId")
        #expect(Self.refusal { try link.value(in: "2026-07-28") } == nil)
    }

    @Test
    func `what a revision does not have is refused with its name`() throws {
        #expect(try Self.refusal(of: #"{"message":"m"}"#, as: MCP.Elicitation.Create.self, in: "2024-11-05") == "elicitation is not in revision 2024-11-05")
        #expect(try Self.refusal(of: "{}", as: MCP.Task.self, in: "2025-06-18") == "a task is not in revision 2025-06-18")
        #expect(try Self.refusal(of: "{}", as: MCP.Task.self, in: "2026-07-28") == "a task is not in revision 2026-07-28")
        #expect(try Self.refusal(of: "[]", as: MCP.Sampling.Message.Body.self, in: "2025-06-18") == "a list of content is not in revision 2025-06-18")
        #expect(Self.refusal { try MCP.Sampling.Message.Body.blocks([]).value(in: "2025-06-18") } == "a list of content is not in revision 2025-06-18")
        #expect(try Self.trip("[]", MCP.Sampling.Message.Body.self, in: "2025-11-25"))
    }

    @Test
    func `only the revision that allows it takes a message without its id`() throws {
        #expect(try Self.refusal(of: "{}", as: MCP.Cancellation.self, in: "2025-06-18") == "missing requestId")
        #expect(Self.refusal { try MCP.Cancellation().value(in: "2025-06-18") } == "missing requestId")
        #expect(try Self.trip("{}", MCP.Cancellation.self, in: "2025-11-25"))
        let failure = #"{"jsonrpc":"2.0","error":{"code":1,"message":"no"}}"#
        #expect(try Self.refusal(of: failure, as: MCP.Failure.self, in: "2025-06-18") == "missing id")
        let error = JSONRPC.Error(code: .init(rawValue: 1), message: "no")
        #expect(Self.refusal { try MCP.Failure(id: nil, error: error).value(in: "2025-06-18") } == "missing id")
        #expect(try Self.trip(failure, MCP.Failure.self, in: "2025-11-25"))
    }

    @Test
    func `a result that asks for input says what it asks or where it was`() throws {
        let empty = "missing inputRequests or requestState"
        #expect(try Self.refusal(of: #"{"resultType":"input_required"}"#, as: MCP.Input.Required.self, in: "2026-07-28") == empty)
        #expect(Self.refusal { try MCP.Input.Required(requests: nil, state: nil).value(in: "2026-07-28") } == empty)
        let asked = #"{"resultType":"input_required","inputRequests":{"r":{"method":"roots/list"}},"requestState":"s"}"#
        #expect(try Self.trip(asked, MCP.Input.Reply<MCP.Tool.Call.Result>.self, in: "2026-07-28"))
    }

    @Test
    func `what cannot be said is not written`() throws {
        let link = MCP.Content.resourceLink(MCP.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "file:///a"), name: "a"))
        #expect(Self.refusal { try MCP.Sampling.Block.content(link).value(in: "2025-11-25") } == "a resource cannot be sampled")
        let result = MCP.Tool.Call.Result(content: [], structuredContent: [1])
        #expect(Self.refusal { try result.value(in: "2025-11-25") } == "structured content is not an object")
        #expect(try result.value(in: "2026-07-28")["structuredContent"] == [1])
    }
}

extension `ModelContextProtocol.Reader Tests` {
    struct Bare: MCP.Request {
        typealias Answer = MCP.Empty
        static let method = MCP.Method.ping
        var meta: MCP.Meta?

        init() {}
        init(_ value: Value, in version: MCP.Version) throws(JSONRPC.Error) {}
        func value(in version: MCP.Version) throws(JSONRPC.Error) -> Value { .null }
    }

    @Test
    func `a message in the wrong envelope is refused`() throws {
        let invalid = "Invalid Request"
        let id = JSONRPC.ID.string("1")
        #expect(Self.refusal { try MCP.Ping(JSONRPC.Request(method: "pong", params: nil, id: id), in: "2025-11-25") } == invalid)
        #expect(Self.refusal { try MCP.Ping(JSONRPC.Request(method: "ping", params: .byPosition([]), id: id), in: "2025-11-25") } == invalid)
        #expect(Self.refusal { try MCP.Initialized(JSONRPC.Request(method: "notifications/initialized", params: nil, id: id), in: "2025-11-25") } == invalid)
        #expect(Self.refusal { try Bare().request(id: id, in: "2025-11-25") } == invalid)
        let list = JSONRPC.Request(method: "tools/list", params: nil, id: id)
        #expect(Self.refusal { try MCP.Tool.List(list, in: "2026-07-28") } == "missing protocol version or client capabilities")
    }

    @Test
    func `what is read is written back`() throws {
        #expect(try Self.trip(#"{"type":"ref/resource","uri":"note://{name}"}"#, MCP.Completion.Reference.self, in: "2025-11-25"))
        #expect(try Self.trip(#"{"type":"integer","minimum":1,"maximum":2.5}"#, MCP.Elicitation.Property.self, in: "2025-11-25"))
        #expect(try Self.trip(#"[{"jsonrpc":"2.0","id":1,"method":"ping"}]"#, MCP.Batch.self, in: "2025-03-26"))
    }

    @Test
    func `a mark that came with a later revision is kept as a member an earlier one does not name`() throws {
        let media = Value(try JSON.parse(#"{"data":"AA==","mimeType":"image/png","_meta":{"a":1}}"#))
        #expect(try MCP.Content.Media(media, in: "2025-03-26").meta == nil)
        #expect(try MCP.Content.Media(media, in: "2025-03-26").value(in: "2025-03-26") == media)
        #expect(try MCP.Content.Media(media, in: "2025-06-18").meta != nil)
        let embedded = Value(try JSON.parse(#"{"resource":{"uri":"note://a","text":"b"},"_meta":{"a":1}}"#))
        #expect(try MCP.Content.Embedded(embedded, in: "2025-03-26").meta == nil)
        #expect(try MCP.Content.Embedded(embedded, in: "2025-03-26").value(in: "2025-03-26") == embedded)
        #expect(try MCP.Content.Embedded(embedded, in: "2025-06-18").meta != nil)
    }

    @Test
    func `each level of a log is graver than the one before`() {
        let levels: [MCP.Logging.Level] = [.debug, .info, .notice, .warning, .error, .critical, .alert, .emergency]
        for (lower, higher) in zip(levels, levels.dropFirst()) {
            #expect(lower < higher)
            #expect(!(higher < lower))
        }
    }

    @Test
    func `no revision lies between a later and an earlier one`() {
        #expect(MCP.Method.revisions("2025-11-25", "2025-06-18") == nil)
        #expect(MCP.Method.revisions("2025-11-25", "2025-11-25") == "2025-11-25"..."2025-11-25")
    }
}
