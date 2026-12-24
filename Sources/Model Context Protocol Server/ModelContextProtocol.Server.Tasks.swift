public import Cardinal
public import Model_Context_Protocol
public import Time

extension ModelContextProtocol.Server {
    // UNFROZEN: the rules for tasks will gain settings; the protocol calls tasks experimental.
    public struct Tasks: Sendable {
        public var longest: Duration
        public var poll: Duration?
        public var limit: Cardinal
        public var now: @Sendable () -> Time.Instant
        public var unguessable: @Sendable () -> String

        public init(
            longest: Duration = .seconds(3_600),
            poll: Duration? = nil,
            limit: Cardinal = 16,
            now: @escaping @Sendable () -> Time.Instant,
            unguessable: @escaping @Sendable () -> String
        ) {
            self.longest = longest
            self.poll = poll
            self.limit = limit
            self.now = now
            self.unguessable = unguessable
        }
    }
}
