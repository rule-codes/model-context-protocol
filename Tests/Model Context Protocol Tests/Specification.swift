import Foundation
import IETF_RFC_8259
import JSON
import JSON_RPC
import Model_Context_Protocol
import Testing

enum Specification {
    typealias Value = IETF.RFC.`8259`.Value
    typealias MCP = ModelContextProtocol

    static func fixture(_ name: String) throws -> Value {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures")
            .appendingPathComponent(name)
        return Value(try JSON.parse(String(contentsOf: url, encoding: .utf8)))
    }

    static func definitions(_ version: MCP.Version) throws -> IETF.RFC.`8259`.Object {
        let schema = try fixture("\(version.rawValue).schema.json")
        return try #require((schema["definitions"] ?? schema["$defs"])?.object)
    }

    static func same(_ lhs: Value, _ rhs: Value) -> Bool {
        switch (lhs, rhs) {
        case (.object(let left), .object(let right)):
            left.count == right.count
                && left.allSatisfy { member in right[member.key].map { same(member.value, $0) } ?? false }

        case (.array(let left), .array(let right)):
            left.count == right.count && zip(left, right).allSatisfy { same($0, $1) }

        case (.number(let left), .number(let right)):
            left.double == right.double

        default:
            lhs == rhs
        }
    }

    static func faults(
        _ value: Value,
        against schema: Value,
        in definitions: IETF.RFC.`8259`.Object,
        at path: String = "$"
    ) -> [String] {
        guard let rules = schema.object else { return schema.bool == false ? ["\(path): nothing fits"] : [] }
        var faults: [String] = []
        if let reference = rules["$ref"]?.string {
            let name = String(reference.split(separator: "/").last ?? "")
            guard let target = definitions[name] else { return ["\(path): no definition \(name)"] }
            faults += self.faults(value, against: target, in: definitions, at: path)
        }
        if let type = rules["type"] {
            let names = type.string.map { [$0] } ?? type.array?.compactMap(\.string) ?? []
            if !names.contains(where: { fits(value, $0) }) { faults.append("\(path): not \(names)") }
        }
        if let constant = rules["const"], !same(constant, value) { faults.append("\(path): not \(constant)") }
        if let allowed = rules["enum"]?.array, !allowed.contains(where: { same($0, value) }) {
            faults.append("\(path): \(value) is not allowed")
        }
        if let parts = rules["allOf"]?.array {
            for part in parts { faults += self.faults(value, against: part, in: definitions, at: path) }
        }
        if let choices = (rules["anyOf"] ?? rules["oneOf"])?.array {
            let tried = choices.map { self.faults(value, against: $0, in: definitions, at: path) }
            if !tried.contains([]) { faults.append("\(path): fits no choice: \(tried.flatMap { $0 }.prefix(4))") }
        }
        if let object = value.object {
            for name in rules["required"]?.array?.compactMap(\.string) ?? [] where object[name] == nil {
                faults.append("\(path): missing \(name)")
            }
            let properties = rules["properties"]?.object
            for member in object {
                if let property = properties?[member.key] {
                    faults += self.faults(member.value, against: property, in: definitions, at: "\(path).\(member.key)")
                } else if let additional = rules["additionalProperties"] {
                    faults += self.faults(member.value, against: additional, in: definitions, at: "\(path).\(member.key)")
                }
            }
        }
        if let array = value.array, let items = rules["items"] {
            for element in array { faults += self.faults(element, against: items, in: definitions, at: "\(path)[]") }
        }
        return faults
    }

    static func fits(_ value: Value, _ type: String) -> Bool {
        switch type {
        case "object": value.object != nil
        case "array": value.array != nil
        case "string": value.string != nil
        case "boolean": value.bool != nil
        case "integer": value.number.map { $0.double == $0.double.rounded() } ?? false
        case "number": value.number != nil
        case "null": value.isNull
        default: false
        }
    }
}
