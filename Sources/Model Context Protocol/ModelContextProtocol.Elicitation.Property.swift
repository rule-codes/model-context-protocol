public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Elicitation {
    @frozen public struct Property: ModelContextProtocol.Representable {
        public var kind: ModelContextProtocol.Elicitation.Property.Kind
        public var title: String?
        public var description: String?
        public var other: IETF.RFC.`8259`.Object

        public init(
            kind: ModelContextProtocol.Elicitation.Property.Kind,
            title: String? = nil,
            description: String? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.kind = kind
            self.title = title
            self.description = description
            self.other = other
        }
    }
}

extension ModelContextProtocol.Elicitation.Property {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let title = try reader.string(ifPresent: "title")
        let description = try reader.string(ifPresent: "description")
        let type = try reader.string("type")
        let defaults = version >= .`2025-11-25`
        let kind: ModelContextProtocol.Elicitation.Property.Kind
        switch type {
        case "boolean":
            kind = .boolean(default: try reader.bool(ifPresent: "default"))

        case "number", "integer":
            kind = .number(
                isInteger: type == "integer",
                minimum: try reader.double(ifPresent: "minimum"),
                maximum: try reader.double(ifPresent: "maximum"),
                default: defaults ? try reader.double(ifPresent: "default") : nil
            )

        case "array":
            try reader.require(.`2025-11-25`, "a choice of several")
            let items = try reader.required("items", \.object)
            let minimum = try reader.int(ifPresent: "minItems")
            let maximum = try reader.int(ifPresent: "maxItems")
            let chosen = try reader.strings(ifPresent: "default")
            let options: ModelContextProtocol.Elicitation.Options
            if let titled = items["anyOf"] {
                options = .titled(try Self.options(titled, in: version))
            } else {
                var item = try ModelContextProtocol.Reader(.object(items), in: version)
                try item.constant("type", "string")
                options = .plain(try item.strings("enum"))
            }
            kind = .choices(options, minimum: minimum, maximum: maximum, default: chosen)

        case "string":
            let chosen = defaults ? try reader.string(ifPresent: "default") : nil
            if let titled = reader.take("oneOf") {
                try reader.require(.`2025-11-25`, "titled options")
                kind = .choice(.titled(try Self.options(titled, in: version)), default: chosen)
            } else if let values = try reader.strings(ifPresent: "enum") {
                if let names = try reader.strings(ifPresent: "enumNames") {
                    kind = .choice(.named(values, names: names), default: chosen)
                } else {
                    kind = .choice(.plain(values), default: chosen)
                }
            } else {
                let format = try reader.optional("format") {
                    $0.string.flatMap(ModelContextProtocol.Elicitation.Format.init(rawValue:))
                }
                kind = .string(
                    minimumLength: try reader.int(ifPresent: "minLength"),
                    maximumLength: try reader.int(ifPresent: "maxLength"),
                    format: format,
                    default: chosen
                )
            }

        default:
            throw ModelContextProtocol.Reader.invalid("unknown property type")
        }
        self.init(kind: kind, title: title, description: description, other: reader.other)
    }

    static func options(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> [ModelContextProtocol.Elicitation.Option] {
        guard let array = value.array else { throw ModelContextProtocol.Reader.invalid("invalid options") }
        var options: [ModelContextProtocol.Elicitation.Option] = []
        options.reserveCapacity(array.count)
        for element in array {
            options.append(try ModelContextProtocol.Elicitation.Option(element, in: version))
        }
        return options
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        let defaults = version >= .`2025-11-25`
        writer.string("title", title)
        writer.string("description", description)
        switch kind {
        case .boolean(let chosen):
            writer.string("type", "boolean")
            writer.bool("default", chosen)

        case .number(let isInteger, let minimum, let maximum, let chosen):
            writer.string("type", isInteger ? "integer" : "number")
            writer.double("minimum", minimum)
            writer.double("maximum", maximum)
            if defaults { writer.double("default", chosen) }

        case .string(let minimum, let maximum, let format, let chosen):
            writer.string("type", "string")
            writer.int("minLength", minimum)
            writer.int("maxLength", maximum)
            writer.string("format", format?.rawValue)
            if defaults { writer.string("default", chosen) }

        case .choice(let options, let chosen):
            writer.string("type", "string")
            switch options {
            case .plain(let values):
                writer.strings("enum", values)

            case .named(let values, let names):
                writer.strings("enum", values)
                writer.strings("enumNames", names)

            case .titled(let options):
                try writer.require(.`2025-11-25`, "titled options")
                try writer.nodes("oneOf", options)
            }
            if defaults { writer.string("default", chosen) }

        case .choices(let options, let minimum, let maximum, let chosen):
            try writer.require(.`2025-11-25`, "a choice of several")
            writer.string("type", "array")
            var items = ModelContextProtocol.Writer(in: version)
            switch options {
            case .plain(let values):
                items.string("type", "string")
                items.strings("enum", values)

            case .titled(let options):
                try items.nodes("anyOf", options)

            case .named:
                throw ModelContextProtocol.Reader.invalid("a choice of several has no enumNames")
            }
            writer.put("items", items.value(keeping: IETF.RFC.`8259`.Object()))
            writer.int("minItems", minimum)
            writer.int("maxItems", maximum)
            writer.strings("default", chosen)
        }
        return writer.value(keeping: other)
    }
}
