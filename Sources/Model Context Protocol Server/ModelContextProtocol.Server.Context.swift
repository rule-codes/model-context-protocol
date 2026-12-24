public import Model_Context_Protocol

extension ModelContextProtocol.Server {
    // UNFROZEN: what a handler may know and do of its request grows with the protocol.
    public struct Context: Sendable {
        public let version: ModelContextProtocol.Version
        public let client: ModelContextProtocol.Implementation?
        public let capabilities: ModelContextProtocol.Capabilities.Client
        public let meta: ModelContextProtocol.Meta?

        let exchange: ModelContextProtocol.Server.Exchange?
    }
}

extension ModelContextProtocol.Server.Context {
    public init(withoutClientIn version: ModelContextProtocol.Version) {
        self.init(
            version: version,
            client: nil,
            capabilities: ModelContextProtocol.Capabilities.Client(),
            meta: nil,
            exchange: nil
        )
    }
}
