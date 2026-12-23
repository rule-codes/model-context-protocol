internal import IETF_RFC_8259
internal import JSON_RPC

extension ModelContextProtocol.Reader {
    mutating func structuredContent() throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value? {
        guard version.initializes else { return take("structuredContent") }
        return try object(ifPresent: "structuredContent").map(IETF.RFC.`8259`.Value.object)
    }
}

extension ModelContextProtocol.Writer {
    mutating func structuredContent(_ content: IETF.RFC.`8259`.Value?) throws(JSON_RPC::JSONRPC.Error) {
        if version.initializes, let content, content.object == nil {
            throw ModelContextProtocol.Reader.invalid("structured content is not an object")
        }
        put("structuredContent", content)
    }
}
