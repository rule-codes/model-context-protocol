public import JSON_RPC

extension JSON_RPC::JSONRPC.Error.Code {
    public static let resourceNotFound = Self(rawValue: -32002)
    public static let urlElicitationRequired = Self(rawValue: -32042)
    public static let headerMismatch = Self(rawValue: -32020)
    public static let missingRequiredClientCapability = Self(rawValue: -32021)
    public static let unsupportedProtocolVersion = Self(rawValue: -32022)
}
