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
}
