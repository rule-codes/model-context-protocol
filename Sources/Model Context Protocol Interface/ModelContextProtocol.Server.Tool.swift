#if Interface
    public import Interface
    public import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.Tool {
        public static func tools<Root: Interface::Interface.Structured & Sendable>(
            of implementation: Root,
            descriptions: [Description] = []
        ) -> [Self]
        where
            Root.Offered.Operations: Operations,
            Root.Offered.Members: Members
        {
            Root.Offered.Operations.tools(of: implementation, at: .root, descriptions: descriptions)
                + Root.Offered.Members.tools(of: implementation, below: .root, descriptions: descriptions)
        }
    }
#endif
