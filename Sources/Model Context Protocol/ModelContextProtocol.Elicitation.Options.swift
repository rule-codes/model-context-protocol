extension ModelContextProtocol.Elicitation {
    @frozen public enum Options: Hashable {
        case plain([String])
        case titled([ModelContextProtocol.Elicitation.Option])
        case named([String], names: [String])
    }
}
