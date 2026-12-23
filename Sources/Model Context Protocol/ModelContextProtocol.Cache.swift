internal import IETF_RFC_8259

extension ModelContextProtocol {
    @frozen public struct Cache: Hashable, Sendable {
        public var milliseconds: Int
        public var scope: ModelContextProtocol.Cache.Scope

        public init(milliseconds: Int = 0, scope: ModelContextProtocol.Cache.Scope = .private) {
            self.milliseconds = milliseconds
            self.scope = scope
        }
    }
}
