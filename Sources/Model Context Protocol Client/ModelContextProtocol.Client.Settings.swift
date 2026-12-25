public import Model_Context_Protocol
import Product_Macro

extension ModelContextProtocol.Client {
    // UNFROZEN: a client will take more settings as the protocol grows.
    @Memberwise
    public struct Settings: Sendable {
        public var info: ModelContextProtocol.Implementation
        public var versions: [ModelContextProtocol.Version] = ModelContextProtocol.Version.all
        public var answers: ModelContextProtocol.Client.Answers = ModelContextProtocol.Client.Answers()
        public var limit: Duration = .seconds(60)
        public var probe: Duration = .seconds(10)
        public var notice: @Sendable (ModelContextProtocol.Client.Notice) -> Void = { _ in }
    }
}
