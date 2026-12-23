#if Interface
    public import Interface
    public import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.Tool {
        // UNFROZEN: the description of a tool will gain fields (title, further annotations).
        public struct Description: Swift.Hashable, Sendable {
            public var operation: ObjectIdentifier
            public var names: [String]?
            public var text: String
            public var name: String?
            public var prefix: String?
            public var environment: ModelContextProtocol.Server.Tool.Environment?
            public var members: [String: String]

            public init<Operation: Interface::Interface.Operation.Declared>(
                _ operation: Operation.Type,
                under names: [String]? = nil,
                name: String? = nil,
                prefix: String? = nil,
                environment: ModelContextProtocol.Server.Tool.Environment? = nil,
                members: [String: String] = [:],
                _ text: String
            ) {
                self.operation = ObjectIdentifier(operation)
                self.names = names
                self.name = name
                self.prefix = prefix
                self.environment = environment
                self.text = text
                self.members = members
            }
        }
    }
#endif
