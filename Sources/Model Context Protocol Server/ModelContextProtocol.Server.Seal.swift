public import Model_Context_Protocol

extension ModelContextProtocol.Server {
    @frozen public struct Seal: Sendable {
        public var close: @Sendable (String) -> String
        public var open: @Sendable (String) -> String?

        public init(
            close: @escaping @Sendable (String) -> String,
            open: @escaping @Sendable (String) -> String?
        ) {
            self.close = close
            self.open = open
        }
    }
}
