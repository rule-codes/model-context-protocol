extension ModelContextProtocol.Elicitation.Property {
    @frozen public enum Kind: Hashable, Sendable {
        case string(
            minimumLength: Int? = nil,
            maximumLength: Int? = nil,
            format: ModelContextProtocol.Elicitation.Format? = nil,
            default: String? = nil
        )
        case number(isInteger: Bool = false, minimum: Double? = nil, maximum: Double? = nil, default: Double? = nil)
        case boolean(default: Bool? = nil)
        case choice(ModelContextProtocol.Elicitation.Options, default: String? = nil)
        case choices(
            ModelContextProtocol.Elicitation.Options,
            minimum: Int? = nil,
            maximum: Int? = nil,
            default: [String]? = nil
        )
    }
}
