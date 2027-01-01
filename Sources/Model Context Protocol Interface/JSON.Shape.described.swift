#if Interface
    import JSON
    import Model_Context_Protocol_Server

    extension JSON.Shape {
        func input(described texts: [String: String]) -> JSON {
            guard case .object = unnamed else { return .object([("type", .string("object"))]) }
            return described(by: texts).schema
        }

        func described(by texts: [String: String], below names: [String] = []) -> Self {
            switch self {
            case .object(let members):
                .object(
                    members.map { member in
                        let names = names + [member.key]
                        var member = member
                        member.description = member.description ?? texts[names.joined(separator: ".")]
                        member.shape = member.shape.described(by: texts, below: names)
                        return member
                    }
                )

            case .array(let element): .array(element.described(by: texts, below: names))
            case .optional(let wrapped): .optional(wrapped.described(by: texts, below: names))
            case .dictionary(let value): .dictionary(value.described(by: texts, below: names))
            case .named(let name, let shape): .named(name, shape.described(by: texts, below: names))
            case .union(let shapes): .union(shapes.map { $0.described(by: texts, below: names) })
            case .any, .string, .boolean, .integer, .number, .choice, .reference: self
            }
        }
    }
#endif
