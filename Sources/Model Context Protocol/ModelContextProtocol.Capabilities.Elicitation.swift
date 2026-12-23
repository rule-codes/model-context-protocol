public import IETF_RFC_8259
public import JSON_RPC

extension ModelContextProtocol.Capabilities {
    @frozen public struct Elicitation: ModelContextProtocol.Representable {
        public var form: IETF.RFC.`8259`.Object?
        public var url: IETF.RFC.`8259`.Object?
        public var other: IETF.RFC.`8259`.Object

        public init(
            form: IETF.RFC.`8259`.Object? = nil,
            url: IETF.RFC.`8259`.Object? = nil,
            other: IETF.RFC.`8259`.Object = IETF.RFC.`8259`.Object()
        ) {
            self.form = form
            self.url = url
            self.other = other
        }
    }
}

extension ModelContextProtocol.Capabilities.Elicitation {
    public init(
        _ value: IETF.RFC.`8259`.Value,
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) {
        var reader = try ModelContextProtocol.Reader(value, in: version)
        let form: IETF.RFC.`8259`.Object? = version >= .`2025-11-25` ? try reader.object(ifPresent: "form") : nil
        let url: IETF.RFC.`8259`.Object? = version >= .`2025-11-25` ? try reader.object(ifPresent: "url") : nil
        self.init(form: form, url: url, other: reader.other)
    }

    public func value(
        in version: ModelContextProtocol.Version
    ) throws(JSON_RPC::JSONRPC.Error) -> IETF.RFC.`8259`.Value {
        var writer = ModelContextProtocol.Writer(in: version)
        if version >= .`2025-11-25` { writer.object("form", form) }
        if version >= .`2025-11-25` { writer.object("url", url) }
        return writer.value(keeping: other)
    }
}
