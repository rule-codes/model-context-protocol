extension ModelContextProtocol.Implementation {
    @frozen public struct Version: Hashable, Sendable {
        public let text: String

        public init(_ text: String) {
            self.text = text
        }
    }
}

extension ModelContextProtocol.Implementation.Version: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.init(value)
    }
}
