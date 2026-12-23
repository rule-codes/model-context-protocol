extension ModelContextProtocol.Elicitation.Create {
    @frozen public enum Mode: Hashable, Sendable {
        case form(ModelContextProtocol.Elicitation.Schema, isNamed: Bool = false)
        case url(String, elicitationID: String? = nil)
    }
}
