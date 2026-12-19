public import Model_Context_Protocol

extension ModelContextProtocol.Server.Tool {
    @frozen public enum Environment: Sendable, Hashable {
        case unmodified
        case modified
    }
}

extension ModelContextProtocol.Server.Tool.Environment {
    public var annotations: ModelContextProtocol.Tool.Annotations {
        ModelContextProtocol.Tool.Annotations(readOnlyHint: self == .unmodified, destructiveHint: false, openWorldHint: false)
    }
}
