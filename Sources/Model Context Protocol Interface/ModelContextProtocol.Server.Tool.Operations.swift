#if Interface
    import IETF_RFC_8259
    public import Interface
    public import JSON
    public import JSON_Operation
    import Model_Context_Protocol
    public import Model_Context_Protocol_Server
    public import Operation

    extension ModelContextProtocol.Server.Tool {
        public protocol Operations: Interface::Interface.List.Operations {
            static func tools<Root: Interface::Interface.Structured & Sendable>(
                of root: Root,
                at path: Interface::Interface.Path<Root, Owner>,
                descriptions: [ModelContextProtocol.Server.Tool.Description]
            ) -> [ModelContextProtocol.Server.Tool]
        }
    }

    extension Interface::Interface.Empty: ModelContextProtocol.Server.Tool.Operations
    where Owner: Interface::Interface.Structured {
        public static func tools<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            at path: Interface::Interface.Path<Root, Owner>,
            descriptions: [ModelContextProtocol.Server.Tool.Description]
        ) -> [ModelContextProtocol.Server.Tool] {
            []
        }
    }

    extension Interface::Interface.Cons: ModelContextProtocol.Server.Tool.Operations
    where
        Head: Interface::Interface.Operation.Declared,
        Head.Input: JSON.Coded,
        Head.Returned: JSON.Service.Returning,
        Head.Returned.Output == Head.Output,
        Tail: ModelContextProtocol.Server.Tool.Operations,
        Tail.Owner == Head.Owner
    {
        public static func tools<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [ModelContextProtocol.Server.Tool.Description]
        ) -> [ModelContextProtocol.Server.Tool] {
            [ModelContextProtocol.Server.Tool(Head.self, of: root, at: path, descriptions: descriptions)] + Tail.tools(of: root, at: path, descriptions: descriptions)
        }
    }

    extension ModelContextProtocol.Server.Tool {
        public init<Root: Interface::Interface.Structured & Sendable, Head: Interface::Interface.Operation.Declared>(
            _ operation: Head.Type,
            of root: Root,
            at path: Interface::Interface.Path<Root, Head.Owner>,
            descriptions: [ModelContextProtocol.Server.Tool.Description] = []
        )
        where
            Head.Input: JSON.Coded,
            Head.Returned: JSON.Service.Returning,
            Head.Returned.Output == Head.Output
        {
            let description = descriptions.first {
                $0.operation == ObjectIdentifier(Head.self) && ($0.names == nil || $0.names == path.names)
            }
            let schema = Head.Input.coder.shape.input(described: description?.members ?? [:])
            let names = (description?.prefix.map { [$0] } ?? []) + path.names + [description?.name ?? Head.name]
            self.init(
                definition: ModelContextProtocol.Tool(
                    name: names.joined(separator: "_"),
                    description: description?.text,
                    inputSchema: IETF.RFC.`8259`.Value(schema),
                    annotations: ModelContextProtocol.Tool.Annotations(of: Head.self, over: description?.environment?.annotations)
                )
            ) { arguments in
                switch await Head.serve(arguments, on: path.child(of: root)) {
                case .invalid(let error):
                    return .failure("invalid arguments: \(error)")

                case .failed(let error):
                    return .failure("\(error)")

                case .unwritable(let error):
                    return .failure("the answer has no JSON: \(error)")

                case .returned(.none):
                    return ModelContextProtocol.Tool.Call.Result(value: .object([]))

                case .returned(.some(let value)):
                    guard value.isObject else {
                        return ModelContextProtocol.Tool.Call.Result(content: [.text(ModelContextProtocol.Content.Text(value.serialize()))], isError: false)
                    }
                    return ModelContextProtocol.Tool.Call.Result(value: value)
                }
            }
        }

        public init<Head: Interface::Interface.Operation.Declared>(
            _ operation: Head.Type,
            of owner: Head.Owner,
            _ description: ModelContextProtocol.Server.Tool.Description? = nil
        )
        where
            Head.Owner: Sendable,
            Head.Input: JSON.Coded,
            Head.Returned: JSON.Service.Returning,
            Head.Returned.Output == Head.Output
        {
            self.init(operation, of: owner, at: .root, descriptions: description.map { [$0] } ?? [])
        }
    }

    extension Interface::Interface.Join: ModelContextProtocol.Server.Tool.Operations
    where Left: ModelContextProtocol.Server.Tool.Operations, Right: ModelContextProtocol.Server.Tool.Operations, Right.Owner == Left.Owner {
        public static func tools<Root: Interface::Interface.Structured & Sendable>(
            of root: Root,
            at path: Interface::Interface.Path<Root, Left.Owner>,
            descriptions: [ModelContextProtocol.Server.Tool.Description]
        ) -> [ModelContextProtocol.Server.Tool] {
            Left.tools(of: root, at: path, descriptions: descriptions)
                + Right.tools(of: root, at: path, descriptions: descriptions)
        }
    }
#endif
