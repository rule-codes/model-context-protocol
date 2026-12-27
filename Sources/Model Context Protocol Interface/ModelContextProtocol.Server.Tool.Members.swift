#if Interface
    public import Interface
    public import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.Tool {
        public protocol Members: Interface::Interface.List.Members {
            static func tools<Root: Interface::Interface.Structured & Sendable>(
                of root: Root,
                below path: Interface::Interface.Path<Root, Parent>,
                descriptions: [ModelContextProtocol.Server.Tool.Description]
            ) -> [ModelContextProtocol.Server.Tool]
        }
    }

    extension Interface::Interface.Empty: ModelContextProtocol.Server.Tool.Members
    where Owner: Interface::Interface.Structured {
        public static func tools<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            below path: Interface::Interface.Path<Root, Owner>,
            descriptions: [ModelContextProtocol.Server.Tool.Description]
        ) -> [ModelContextProtocol.Server.Tool] {
            []
        }
    }

    extension Interface::Interface.Cons: ModelContextProtocol.Server.Tool.Members
    where
        Head: Interface::Interface.Member,
        Head.Value.Structure.Offered.Operations: ModelContextProtocol.Server.Tool.Operations,
        Head.Value.Structure.Offered.Members: ModelContextProtocol.Server.Tool.Members,
        Tail: ModelContextProtocol.Server.Tool.Members,
        Tail.Parent == Head.Owner
    {
        public static func tools<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            below path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [ModelContextProtocol.Server.Tool.Description]
        ) -> [ModelContextProtocol.Server.Tool] {
            let child = path.appending(Head.self)
            return Head.Value.Structure.Offered.Operations.tools(of: root, at: child, descriptions: descriptions)
                + Head.Value.Structure.Offered.Members.tools(of: root, below: child, descriptions: descriptions)
                + Tail.tools(of: root, below: path, descriptions: descriptions)
        }
    }

    extension Interface::Interface.Join: ModelContextProtocol.Server.Tool.Members
    where Left: ModelContextProtocol.Server.Tool.Members, Right: ModelContextProtocol.Server.Tool.Members, Right.Parent == Left.Parent {
        public static func tools<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            below path: Interface::Interface.Path<Root, Left.Parent>,
            descriptions: [ModelContextProtocol.Server.Tool.Description]
        ) -> [ModelContextProtocol.Server.Tool] {
            Left.tools(of: root, below: path, descriptions: descriptions)
                + Right.tools(of: root, below: path, descriptions: descriptions)
        }
    }
#endif
