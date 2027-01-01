import IETF_RFC_8259
import JSON
import Testing

@testable import Model_Context_Protocol_Server

@Suite
struct `JSON.Shape Tests` {
    static let tree = JSON.Shape.named(
        "Tree",
        .object([JSON.Shape.Member(key: "branches", shape: .array(.reference("Tree")), isRequired: true, description: nil)])
    )

    @Test
    func `a shape that holds itself is defined under its name`() throws {
        let body = ##"{"type":"object","properties":{"branches":{"type":"array","items":{"$ref":"#/$defs/Tree"}}},"required":["branches"]"##
        #expect(Self.tree.schema == (try JSON.parse(body + #","$defs":{"Tree":\#(body)}}}"#)))
    }

    @Test
    func `a shape that is used twice is defined once`() throws {
        let leaf = JSON.Shape.named("Leaf", .number)
        let pair = JSON.Shape.object([
            JSON.Shape.Member(key: "a", shape: leaf, isRequired: false, description: nil),
            JSON.Shape.Member(key: "b", shape: .dictionary(leaf), isRequired: false, description: nil),
            JSON.Shape.Member(key: "c", shape: .any, isRequired: false, description: nil),
        ])
        let expected = ##"{"type":"object","properties":{"a":{"$ref":"#/$defs/Leaf"},"b":{"type":"object","additionalProperties":{"$ref":"#/$defs/Leaf"}},"c":{}},"$defs":{"Leaf":{"type":"number"}}}"##
        #expect(pair.schema == (try JSON.parse(expected)))
    }

    @Test
    func `a union is any of its shapes, and defines what they name`() throws {
        let union = JSON.Shape.union([.choice(["a"]), .named("Leaf", .number)])
        let expected = ##"{"anyOf":[{"type":"string","enum":["a"]},{"$ref":"#/$defs/Leaf"}],"$defs":{"Leaf":{"type":"number"}}}"##
        #expect(union.schema == (try JSON.parse(expected)))
    }

    @Test
    func `a member says what it is and defines what it names`() throws {
        let plain = JSON.Shape.Member(key: "size", shape: .integer, isRequired: true, description: "How large.")
        #expect(plain.schema == (try JSON.parse(#"{"type":"integer","description":"How large."}"#)))
        let named = JSON.Shape.Member(key: "leaf", shape: .named("Leaf", .number), isRequired: true, description: nil)
        #expect(named.schema == (try JSON.parse(##"{"$ref":"#/$defs/Leaf","$defs":{"Leaf":{"type":"number"}}}"##)))
    }

    @Test
    func `a mark is added to an object and takes no other mark's place`() {
        typealias Value = IETF.RFC.`8259`.Value
        let bare: Value = ["a": 1]
        #expect(bare.marked("k", 2) == ["a": 1, "_meta": ["k": 2]])
        #expect(bare.marked("k", 2).marked("l", 3) == ["a": 1, "_meta": ["k": 2, "l": 3]])
        #expect(bare.marked("k", 2).marked("k", 3) == ["a": 1, "_meta": ["k": 2]])
        #expect(Value.string("a").marked("k", 2) == "a")
    }
}
