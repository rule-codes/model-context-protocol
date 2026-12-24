#if HTTP
    import IETF_RFC_9110

    extension IETF.RFC.`9110`.Field.Name {
        static let protocolVersion = Self(unchecked: "MCP-Protocol-Version")
        static let sessionID = Self(unchecked: "Mcp-Session-Id")
        static let messageMethod = Self(unchecked: "Mcp-Method")
        static let messageTarget = Self(unchecked: "Mcp-Name")
        static let lastEventID = Self(unchecked: "Last-Event-ID")
        static let accelBuffering = Self(unchecked: "X-Accel-Buffering")

        static func parameter(_ name: String) -> Self { Self(unchecked: "Mcp-Param-\(name)") }
    }
#endif
