public import IETF_RFC_8259

extension ModelContextProtocol.Capabilities {
    @frozen public struct Tools: Sendable, Hashable {
        public var listChanged: Bool

        public init(listChanged: Bool = false) {
            self.listChanged = listChanged
        }
    }
}

extension ModelContextProtocol.Capabilities.Tools {
    public var value: IETF.RFC.`8259`.Value {
        .object(IETF.RFC.`8259`.Object([("listChanged", .bool(listChanged))]))
    }
}
