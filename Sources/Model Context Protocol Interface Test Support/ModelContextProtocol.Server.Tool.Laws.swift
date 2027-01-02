#if Interface
    public import Interface
    public import Model_Context_Protocol
    public import Model_Context_Protocol_Interface
    public import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.Tool {
        public enum Laws {}
    }

    extension ModelContextProtocol.Server.Tool.Laws {
        public static func names<Root: Interface::Interface.Structured & Sendable>(of root: Root) -> Bool
        where
            Root.Structure.Offered.Operations: ModelContextProtocol.Server.Tool.Operations,
            Root.Structure.Offered.Members: ModelContextProtocol.Server.Tool.Members
        {
            let names = ModelContextProtocol.Server.Tool.tools(of: root).map(\.definition.name)
            return Set(names).count == names.count
        }
    }
#endif
