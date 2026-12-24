public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    // UNFROZEN: a client will take more settings as the protocol grows.
    public struct Settings: Sendable {
        public var info: ModelContextProtocol.Implementation
        public var versions: [ModelContextProtocol.Version]
        public var answers: ModelContextProtocol.Client.Answers
        public var limit: Duration
        public var probe: Duration
        public var notice: @Sendable (ModelContextProtocol.Client.Notice) -> Void

        public init(
            info: ModelContextProtocol.Implementation,
            versions: [ModelContextProtocol.Version] = ModelContextProtocol.Version.all,
            answers: ModelContextProtocol.Client.Answers = ModelContextProtocol.Client.Answers(),
            limit: Duration = .seconds(60),
            probe: Duration = .seconds(10),
            notice: @escaping @Sendable (ModelContextProtocol.Client.Notice) -> Void = { _ in }
        ) {
            self.info = info
            self.versions = versions
            self.answers = answers
            self.limit = limit
            self.probe = probe
            self.notice = notice
        }
    }
}
