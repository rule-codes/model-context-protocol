public import Cardinal
public import Model_Context_Protocol
import Product_Macro
public import Time

extension ModelContextProtocol.Server {
    // UNFROZEN: the rules for tasks will gain settings; the protocol calls tasks experimental.
    @Memberwise
    public struct Tasks: Sendable {
        public var longest: Duration = .seconds(3_600)
        public var poll: Duration?
        public var limit: Cardinal = 16
        public var now: @Sendable () -> Time.Instant
        public var unguessable: @Sendable () -> String
    }
}
