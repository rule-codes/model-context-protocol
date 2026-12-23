extension ModelContextProtocol.Sampling {
    @frozen public enum Context: String, ModelContextProtocol.Representable {
        case none
        case thisServer
        case allServers
    }
}
