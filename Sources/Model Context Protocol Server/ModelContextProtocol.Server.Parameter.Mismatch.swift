import Model_Context_Protocol

extension ModelContextProtocol.Server.Parameter {
    public struct Mismatch: Swift.Error, Sendable, Hashable {
        public var name: String

        public init(name: String) {
            self.name = name
        }
    }
}
