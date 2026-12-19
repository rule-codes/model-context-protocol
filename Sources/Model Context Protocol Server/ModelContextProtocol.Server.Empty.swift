import JSON

extension ModelContextProtocol.Server {
    @frozen public struct Empty: Equatable, Hashable, Sendable {
        public init() {}
    }
}

extension ModelContextProtocol.Server.Empty: ModelContextProtocol.Server.Input {
    public static var parameters: [ModelContextProtocol.Server.Parameter] { [] }

    @inlinable
    public static var coder: Coder { Coder() }
}
