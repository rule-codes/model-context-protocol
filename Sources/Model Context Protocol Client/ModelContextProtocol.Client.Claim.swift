public import Model_Context_Protocol

extension ModelContextProtocol.Client {
    @frozen public struct Claim: Hashable {
        public let untrusted: String

        public init(untrusted: String) {
            self.untrusted = untrusted
        }
    }
}
