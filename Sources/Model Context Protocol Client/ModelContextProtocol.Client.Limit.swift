public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    @frozen public enum Limit: Hashable {
        case standard
        case after(Duration)
        case none
    }
}
