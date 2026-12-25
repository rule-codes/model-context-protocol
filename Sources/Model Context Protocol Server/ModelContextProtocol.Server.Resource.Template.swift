public import IETF_RFC_3986
public import IETF_RFC_6570
public import IETF_RFC_6838
public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Server.Resource {
    // UNFROZEN: it holds a matcher, whose layout is the matcher's own.
    public struct Template: Sendable {
        public let definition: ModelContextProtocol.Resource.Template
        public var read: Read

        let matcher: IETF.RFC.`6570`.Template.Matcher

        public init(
            _ template: IETF.RFC.`6570`.Template,
            name: String,
            title: String? = nil,
            description: String? = nil,
            mimeType: IETF.RFC.`6838`.MediaType? = nil,
            annotations: ModelContextProtocol.Annotations? = nil,
            icons: [ModelContextProtocol.Icon]? = nil,
            read: @escaping Read
        ) throws(IETF.RFC.`6570`.Template.Matcher.Error) {
            self.matcher = try IETF.RFC.`6570`.Template.Matcher(template)
            self.definition = ModelContextProtocol.Resource.Template(
                uriTemplate: template.value,
                name: name,
                title: title,
                description: description,
                mimeType: mimeType,
                annotations: annotations,
                icons: icons
            )
            self.read = read
        }
    }
}

extension ModelContextProtocol.Server.Resource.Template {
    public typealias Read =
        @Sendable (_ uri: IETF.RFC.`3986`.URI, _ values: [String: String], _ context: ModelContextProtocol.Server.Context)
        async throws(JSON_RPC::JSONRPC.Error) -> ModelContextProtocol.Resource.Read.Result?
}
