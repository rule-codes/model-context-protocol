import IETF_RFC_8259
package import JSON_RPC
package import Model_Context_Protocol

extension JSON_RPC::JSONRPC.Error {
    static let cancelled = Self(code: .internalError, message: "The request was cancelled")
    static let gone = Self(code: .internalError, message: "There is no client to ask")
    static let unknownMethod = Self(code: .methodNotFound, message: "Method not found")

    static func invalid(_ message: String) -> Self { Self(code: .invalidParams, message: message) }

    static func missing(resource asked: String, in version: ModelContextProtocol.Version) -> Self {
        Self(
            code: version.initializes ? .resourceNotFound : .invalidParams,
            message: "Resource not found",
            data: .object(["uri": .string(asked)])
        )
    }

    package static func unsupported(
        _ requested: ModelContextProtocol.Version,
        by versions: [ModelContextProtocol.Version]
    ) throws(Self) -> Self {
        let names = versions.map(\.rawValue).joined(separator: ", ")
        return Self(
            code: .unsupportedProtocolVersion,
            message: "Unsupported protocol version \(requested), supported are \(names)",
            data: try ModelContextProtocol.Version.Unsupported(supported: versions, requested: requested)
                .value(in: .`2026-07-28`)
        )
    }
}
