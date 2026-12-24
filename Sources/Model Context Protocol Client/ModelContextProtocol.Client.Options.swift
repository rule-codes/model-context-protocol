public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    // UNFROZEN: a request will take more settings of its own.
    public struct Options: Sendable {
        public var limit: ModelContextProtocol.Client.Limit
        public var progress: (@Sendable (ModelContextProtocol.Progress) -> Void)?

        public init(
            limit: ModelContextProtocol.Client.Limit = .standard,
            progress: (@Sendable (ModelContextProtocol.Progress) -> Void)? = nil
        ) {
            self.limit = limit
            self.progress = progress
        }
    }
}
