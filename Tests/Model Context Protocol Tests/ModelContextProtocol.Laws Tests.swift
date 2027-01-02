import JSON_RPC
import Model_Context_Protocol
import Model_Context_Protocol_Test_Support
import Testing

@Suite
struct `ModelContextProtocol.Laws Tests` {

    @Test
    func `a version and a notification survive the wire`() throws {
        #expect(try ModelContextProtocol.Laws.reads(ModelContextProtocol.Version.`2025-11-25`, in: "2025-11-25"))
        #expect(try ModelContextProtocol.Laws.delivers(ModelContextProtocol.Tool.ListChanged(), in: "2025-11-25"))
    }

    @Test
    func `a ping keeps its meta and is delivered as a request`() throws {
        var meta = ModelContextProtocol.Meta()
        meta.relatedTaskID = "task"
        #expect(try ModelContextProtocol.Laws.keeps(meta, of: ModelContextProtocol.Ping(), in: "2025-11-25"))
        #expect(try ModelContextProtocol.Laws.delivers(ModelContextProtocol.Ping(meta: meta), id: .string("1"), in: "2025-11-25"))
    }
}
