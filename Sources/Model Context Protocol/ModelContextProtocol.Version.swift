public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol {
    @frozen public struct Version: RawRepresentable, ModelContextProtocol.Representable {
        public var rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

extension ModelContextProtocol.Version {
    public static let `2024-11-05` = Self(rawValue: "2024-11-05")
    public static let `2025-03-26` = Self(rawValue: "2025-03-26")
    public static let `2025-06-18` = Self(rawValue: "2025-06-18")
    public static let `2025-11-25` = Self(rawValue: "2025-11-25")
    public static let `2026-07-28` = Self(rawValue: "2026-07-28")

    public static let all: [ModelContextProtocol.Version] = [
        .`2026-07-28`, .`2025-11-25`, .`2025-06-18`, .`2025-03-26`, .`2024-11-05`,
    ]

    public var initializes: Bool {
        self < .`2026-07-28`
    }

    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        guard let revision = value.string else {
            throw JSON_RPC::JSONRPC.Error(code: .invalidParams, message: "expected a revision")
        }
        self.init(rawValue: revision)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        .string(rawValue)
    }
}

extension ModelContextProtocol.Version: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.init(rawValue: value)
    }
}

extension ModelContextProtocol.Version: CustomStringConvertible {
    public var description: String {
        rawValue
    }
}

extension ModelContextProtocol.Version: Comparable {
    public static func < (lhs: ModelContextProtocol.Version, rhs: ModelContextProtocol.Version) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
