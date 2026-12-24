public import JSON_RPC
public import Model_Context_Protocol

extension ModelContextProtocol.Server {
    @frozen public struct Completion: Sendable {
        public var argument: String
        public var reference: ModelContextProtocol.Completion.Reference
        public var complete: Complete

        public init(
            of argument: String,
            in reference: ModelContextProtocol.Completion.Reference,
            complete: @escaping Complete
        ) {
            self.argument = argument
            self.reference = reference
            self.complete = complete
        }
    }
}

extension ModelContextProtocol.Server.Completion {
    public typealias Complete =
        @Sendable (_ typed: String, _ chosen: [String: String], _ context: ModelContextProtocol.Server.Context) async throws(JSON_RPC::JSONRPC.Error)
        -> [String]
}

extension ModelContextProtocol.Server.Completion {
    func completes(_ other: ModelContextProtocol.Completion.Reference) -> Bool {
        switch (reference, other) {
        case (.prompt(let name, _), .prompt(let asked, _)): name == asked
        case (.resource(let uri), .resource(let asked)): uri == asked
        default: false
        }
    }
}
