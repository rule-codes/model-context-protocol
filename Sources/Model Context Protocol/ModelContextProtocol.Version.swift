public import IETF_RFC_8259

extension ModelContextProtocol {
    @frozen public struct Version: RawRepresentable, Sendable, Hashable {
        public var rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

extension ModelContextProtocol.Version {
    public var value: IETF.RFC.`8259`.Value {
        .string(self.rawValue)
    }
}

extension ModelContextProtocol.Version: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.init(rawValue: value)
    }
}

extension ModelContextProtocol.Version {
    public static let all: [ModelContextProtocol.Version] = ["2025-11-25", "2025-06-18", "2025-03-26", "2024-11-05"]
}

extension ModelContextProtocol.Version: Comparable {
    public static func < (lhs: ModelContextProtocol.Version, rhs: ModelContextProtocol.Version) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
