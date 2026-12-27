import JSON
import Model_Context_Protocol_Server
import Testing

@Suite
struct `ModelContextProtocol.Server.Parameter.texts Tests` {
    static let parameters: [ModelContextProtocol.Server.Parameter] = [
        .init(name: "number", schema: .integer, isRequired: false),
        .init(name: "name", schema: .string),
        .init(name: "kind", schema: .choice(["a", "b"]), isRequired: false),
    ]

    @Test
    func `each given argument is its text, and an absent or null one is not given`() throws {
        let texts = try Self.parameters.texts(of: .object([("number", .number(7)), ("name", "Ann"), ("kind", .null)]))
        #expect(texts == ["number": "7", "name": "Ann"])
        #expect(try Self.parameters.texts(of: .object([("number", "7"), ("name", ""), ("kind", "b")])) == ["number": "7", "name": "", "kind": "b"])
    }

    @Test
    func `an argument that does not fit, or a required one that is missing, names its parameter`() {
        #expect(throws: ModelContextProtocol.Server.Parameter.Mismatch(name: "name")) { try Self.parameters.texts(of: .object([])) }
        #expect(throws: ModelContextProtocol.Server.Parameter.Mismatch(name: "number")) {
            try Self.parameters.texts(of: .object([("number", "seven"), ("name", "Ann")]))
        }
        #expect(throws: ModelContextProtocol.Server.Parameter.Mismatch(name: "kind")) {
            try Self.parameters.texts(of: .object([("name", "Ann"), ("kind", "c")]))
        }
    }
}
