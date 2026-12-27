public import JSON
import Model_Context_Protocol

extension Swift.Array where Element == ModelContextProtocol.Server.Parameter {
    public func texts(of arguments: JSON) throws(ModelContextProtocol.Server.Parameter.Mismatch) -> [String: String] {
        var texts: [String: String] = [:]
        for parameter in self {
            let value = arguments[parameter.name]
            if value.isNull {
                guard !parameter.isRequired else { throw .init(name: parameter.name) }
                continue
            }
            let text: String?
            switch parameter.schema {
            case .string: text = String(Optional(value))
            case .choice(let values): text = String(Optional(value)).flatMap { values.contains($0) ? $0 : nil }
            case .integer: text = (Int(value) ?? String(Optional(value)).flatMap { Int($0) }).map { "\($0)" }
            case .boolean: text = Bool(value).map { "\($0)" }
            case .number, .array, .object: text = nil
            }
            guard let text else { throw .init(name: parameter.name) }
            texts[parameter.name] = text
        }
        return texts
    }
}
