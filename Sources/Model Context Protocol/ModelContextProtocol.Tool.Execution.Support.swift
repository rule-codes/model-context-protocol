extension ModelContextProtocol.Tool.Execution {
    @frozen public enum Support: String, ModelContextProtocol.Representable {
        case forbidden
        case optional
        case required
    }
}
