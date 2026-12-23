extension ModelContextProtocol {
    public protocol Message: ModelContextProtocol.Representable {
        static var method: ModelContextProtocol.Method { get }
        var meta: ModelContextProtocol.Meta? { get set }
    }
}
