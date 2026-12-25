internal import IETF_RFC_8259

extension ModelContextProtocol {
    @frozen public struct Cache: Hashable, Sendable {
        public var timeToLive: Duration
        public var scope: ModelContextProtocol.Cache.Scope

        public init(timeToLive: Duration = .zero, scope: ModelContextProtocol.Cache.Scope = .private) {
            self.timeToLive = timeToLive
            self.scope = scope
        }
    }
}
