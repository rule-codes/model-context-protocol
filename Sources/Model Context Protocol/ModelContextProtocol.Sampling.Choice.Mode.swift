extension ModelContextProtocol.Sampling.Choice {
    @frozen public enum Mode: String, ModelContextProtocol.Representable {
        case auto
        case required
        case none
    }
}
