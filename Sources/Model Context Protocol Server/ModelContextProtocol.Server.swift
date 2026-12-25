public import Cardinal
public import Model_Context_Protocol
import Product_Macro

extension ModelContextProtocol {
    // UNFROZEN: a server will hold more as the protocol grows.
    @Memberwise
    public struct Server: Sendable {
        public var info: ModelContextProtocol.Implementation
        public var instructions: String?
        public var tools: [ModelContextProtocol.Server.Tool] = []
        public var resources: [ModelContextProtocol.Server.Resource] = []
        public var templates: [ModelContextProtocol.Server.Resource.Template] = []
        public var prompts: [ModelContextProtocol.Server.Prompt] = []
        public var completions: [ModelContextProtocol.Server.Completion] = []
        public var logs: Bool = false
        public var tasks: ModelContextProtocol.Server.Tasks?
        public var seal: ModelContextProtocol.Server.Seal?
        public var page: Cardinal?
        public var cache: ModelContextProtocol.Cache = ModelContextProtocol.Cache()
        public var versions: [ModelContextProtocol.Version] = ModelContextProtocol.Version.all
    }
}

extension ModelContextProtocol.Server {
    public init(
        name: String,
        version: ModelContextProtocol.Implementation.Version,
        instructions: String? = nil,
        tools: [ModelContextProtocol.Server.Tool]
    ) {
        self.init(
            info: ModelContextProtocol.Implementation(name: name, version: version),
            instructions: instructions,
            tools: tools
        )
    }
}

extension ModelContextProtocol.Server {
    public func respond(to line: String) async -> String? {
        let connection = Connection(to: Instance(self), isLive: false, send: Connection.unheard)
        switch connection.accept(line, to: Connection.unheard) {
        case .nothing: return nil
        case .refused(let response), .answered(let response): return Connection.line(response)
        case .called(let call): return await call.answer().map(Connection.line)

        case .batch(let calls, var responses):
            for call in calls {
                if let response = await call.answer() { responses.append(response) }
            }
            return responses.isEmpty ? nil : Connection.line(responses)
        }
    }
}
