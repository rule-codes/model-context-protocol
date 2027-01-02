#if Interface
    import Interface
    import JSON
    import Model_Context_Protocol_Interface_Test_Support
    import Model_Context_Protocol_Server
    @testable import Model_Context_Protocol_Interface
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    enum `ModelContextProtocol Interface Tests` {}

    extension `ModelContextProtocol Interface Tests` {
        static func server(
            log: Depot.Log = Depot.Log(),
            descriptions: [ModelContextProtocol.Server.Tool.Description] = []
        ) -> ModelContextProtocol.Server {
            ModelContextProtocol.Server(
                name: "depot",
                version: "1.0.0",
                tools: ModelContextProtocol.Server.Tool.tools(of: Depot.API.fake(log: log), descriptions: descriptions)
            )
        }

        static func call(
            _ name: String,
            _ arguments: String,
            on server: ModelContextProtocol.Server = server()
        ) async throws(JSON.Error) -> JSON {
            let line = #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"\#(name)","arguments":\#(arguments)}}"#
            guard let response = await server.respond(to: line) else { return JSON.null }
            return try JSON.parse(response).result
        }

        static func list(_ server: ModelContextProtocol.Server = server()) async throws(JSON.Error) -> [JSON] {
            let line = #"{"jsonrpc":"2.0","id":1,"method":"tools/list"}"#
            guard let response = await server.respond(to: line) else { return [] }
            return try JSON.parse(response).result.tools.array ?? []
        }

        @Suite(.hang)
        struct Test {
            @Test
            func `An interface gives one tool per operation, its own first and then each child's, named by the path`() async throws {
                let tools = try await `ModelContextProtocol Interface Tests`.list()
                #expect(tools.map { String($0.name) } == ["ping", "parcels_create", "parcels_retrieve", "parcels_cancel", "parcels_labels"])
                #expect(tools.allSatisfy { $0.description == JSON.null && $0.annotations == JSON.null })
            }

            @Test
            func `An interface of several children gives the tools of each, in their order`() {
                let room = House.Room(enter: { _ in true })
                let tools = ModelContextProtocol.Server.Tool.tools(of: House.API(attic: room, cellar: room, hall: room))
                #expect(tools.map(\.definition.name) == ["attic_enter", "cellar_enter", "hall_enter"])
            }

            @Test
            func `An interface of several children keeps the law of its tools`() {
                let room = House.Room(enter: { _ in true })
                #expect(ModelContextProtocol.Server.Tool.Laws.names(of: House.API(attic: room, cellar: room, hall: room)))
            }

            @Test
            func `An interface that offers less gives tools for what it offers only`() {
                #expect(ModelContextProtocol.Server.Tool.tools(of: Vault.API.fake).map(\.definition.name) == ["count"])
            }

            @Test
            func `A tool's schema is the keys its input's coder reads, with the required ones listed`() async throws {
                let tools = try await `ModelContextProtocol Interface Tests`.list()
                #expect(
                    tools[1].inputSchema
                        == (try JSON.parse(
                            #"""
                            {"type":"object","properties":{"draft":{"type":"object","properties":{"label":{"type":"string"},"weight":{"type":"integer"}},"required":["label","weight"]},"rush_order":{"anyOf":[{"type":"boolean"},{"type":"null"}]}},"required":["draft"]}
                            """#
                        ))
                )
                #expect(tools[0].inputSchema == (try JSON.parse(#"{"type":"object","properties":{}}"#)))
                #expect(
                    tools[4].inputSchema
                        == (try JSON.parse(#"{"type":"object","properties":{"heavier_than":{"type":"integer"}},"required":["heavier_than"]}"#))
                )
            }

            @Test
            func `A tool with an argument that holds itself defines it once and refers to it`() async throws {
                let api = Outline.API(count: { input in input.root.items.count })
                let server = ModelContextProtocol.Server(name: "outline", version: "1.0.0", tools: ModelContextProtocol.Server.Tool.tools(of: api))
                let tools = try await `ModelContextProtocol Interface Tests`.list(server)
                #expect(
                    tools.first?.inputSchema
                        == (try JSON.parse(
                            #"""
                            {"type":"object","properties":{"root":{"$ref":"#/$defs/Item"}},"required":["root"],"$defs":{"Item":{"type":"object","properties":{"title":{"type":"string"},"items":{"type":"array","items":{"$ref":"#/$defs/Item"}}},"required":["title","items"]}}}
                            """#
                        ))
                )
                let answer = try await `ModelContextProtocol Interface Tests`.call("count", #"{"root":{"title":"a","items":[{"title":"b","items":[]}]}}"#, on: server)
                #expect(Bool(answer.isError) == false)
            }

            @Test
            func `A call reads its arguments by the listed keys and returns the output as structured content and text`() async throws {
                let created = try await `ModelContextProtocol Interface Tests`.call("parcels_create", #"{"draft":{"label":"lamp","weight":2},"rush_order":true}"#)
                #expect(Bool(created.isError) == false)
                #expect(created.structuredContent == (try JSON.parse(#"{"id":"p-1","label":"lamp","weight":2,"rush_order":true}"#)))
                #expect(try JSON.parse(String(created.content[0].text)) == created.structuredContent)

                let plain = try await `ModelContextProtocol Interface Tests`.call("parcels_create", #"{"draft":{"label":"lamp","weight":2}}"#)
                #expect(plain.structuredContent == (try JSON.parse(#"{"id":"p-1","label":"lamp","weight":2}"#)))

                let retrieved = try await `ModelContextProtocol Interface Tests`.call("parcels_retrieve", #"{"id":"p-7"}"#)
                #expect(String(retrieved.structuredContent.label) == "books")
            }

            @Test
            func `An output that is not a JSON object is text alone`() async throws {
                let ping = try await `ModelContextProtocol Interface Tests`.call("ping", "{}")
                #expect(Bool(ping.isError) == false)
                #expect(String(ping.content[0].text) == "true")
                #expect(ping.structuredContent == JSON.null)

                let labels = try await `ModelContextProtocol Interface Tests`.call("parcels_labels", #"{"heavier_than":1}"#)
                #expect(String(labels.content[0].text) == #"["books","lamp"]"#)
                #expect(labels.structuredContent == JSON.null)
            }

            @Test
            func `An operation with no output runs and returns the empty object`() async throws {
                let log = Depot.Log()
                let result = try await `ModelContextProtocol Interface Tests`.call("parcels_cancel", #"{"id":"p-7"}"#, on: `ModelContextProtocol Interface Tests`.server(log: log))
                #expect(Bool(result.isError) == false)
                #expect(result.structuredContent == (try JSON.parse("{}")))
                #expect(log.cancelled.withLock { $0 } == ["p-7"])
            }

            @Test
            func `A thrown failure and arguments the coder refuses are failed results, not protocol errors`() async throws {
                let log = Depot.Log()
                let server = `ModelContextProtocol Interface Tests`.server(log: log)
                let missing = try await `ModelContextProtocol Interface Tests`.call("parcels_retrieve", #"{"id":"none"}"#, on: server)
                #expect(Bool(missing.isError) == true)
                #expect(String(missing.structuredContent.error) == #"missing("none")"#)

                let refused = try await `ModelContextProtocol Interface Tests`.call("parcels_cancel", #"{"id":"none"}"#, on: server)
                #expect(Bool(refused.isError) == true)
                #expect(log.cancelled.withLock { $0 }.isEmpty)

                let unread = try await `ModelContextProtocol Interface Tests`.call("parcels_retrieve", #"{"identifier":"p-7"}"#, on: server)
                #expect(Bool(unread.isError) == true)
                #expect(String(unread.structuredContent.error).hasPrefix("invalid arguments: "))
            }

            @Test
            func `An output that has no JSON is a failed result that states the reason`() async throws {
                let tools = ModelContextProtocol.Server.Tool.tools(of: Scale.API(weigh: { _ in .nan }))
                let server = ModelContextProtocol.Server(name: "scale", version: "1.0.0", tools: tools)
                let weighed = try await `ModelContextProtocol Interface Tests`.call("weigh", "{}", on: server)
                #expect(Bool(weighed.isError) == true)
                let reason = JSON.Error.typeMismatch(expected: "a finite number", got: "nan")
                #expect(String(weighed.structuredContent.error) == "the answer has no JSON: \(reason)")
            }

            @Test
            func `A description is a value given per operation`() async throws {
                let server = `ModelContextProtocol Interface Tests`.server(descriptions: [
                    ModelContextProtocol.Server.Tool.Description(Depot.Parcels.Retrieve.self, "Reads one parcel by its id."),
                    ModelContextProtocol.Server.Tool.Description(Depot.API.Ping.self, under: ["elsewhere"], "Never used."),
                    ModelContextProtocol.Server.Tool.Description(Depot.Parcels.Cancel.self, under: ["parcels"], "Cancels one parcel."),
                ])
                let tools = try await `ModelContextProtocol Interface Tests`.list(server)
                #expect(String(tools[2].description) == "Reads one parcel by its id.")
                #expect(String(tools[3].description) == "Cancels one parcel.")
                #expect(tools[0].description == JSON.null && tools[1].description == JSON.null && tools[4].description == JSON.null)
            }

            @Test
            func `A description's members reach a member below another by its path`() async throws {
                let server = `ModelContextProtocol Interface Tests`.server(descriptions: [
                    ModelContextProtocol.Server.Tool.Description(
                        Depot.Parcels.Create.self,
                        members: ["draft": "The parcel wanted.", "draft.label": "What it holds.", "label": "Never used."],
                        "Makes a parcel."
                    )
                ])
                let tools = try await `ModelContextProtocol Interface Tests`.list(server)
                #expect(
                    tools[1].inputSchema
                        == (try JSON.parse(
                            #"""
                            {"type":"object","properties":{"draft":{"type":"object","properties":{"label":{"type":"string","description":"What it holds."},"weight":{"type":"integer"}},"required":["label","weight"],"description":"The parcel wanted."},"rush_order":{"anyOf":[{"type":"boolean"},{"type":"null"}]}},"required":["draft"]}
                            """#
                        ))
                )
            }

            @Test
            func `One operation gives one tool, its name led by the description's prefix and its annotations by its environment`() async throws {
                let api = Depot.API.fake(log: Depot.Log())
                let ping = ModelContextProtocol.Server.Tool(
                    Depot.API.Ping.self,
                    of: api,
                    ModelContextProtocol.Server.Tool.Description(Depot.API.Ping.self, prefix: "depot", environment: .unmodified, "Answers whether the depot is up.")
                )
                #expect(ping.definition.name == "depot_ping")
                #expect(ping.definition.description == "Answers whether the depot is up.")
                #expect(ping.definition.annotations?.readOnlyHint == true)
                let plain = ModelContextProtocol.Server.Tool(Depot.API.Ping.self, of: api)
                #expect(plain.definition.name == "ping")
                #expect(plain.definition.annotations == nil)
                let answer = await ping.call(.object([]))
                #expect(answer.isError != true)
            }

            @Test
            func `A description's name stands in for the operation's, below the same children, and the tool is called by it`() async throws {
                let server = `ModelContextProtocol Interface Tests`.server(descriptions: [
                    ModelContextProtocol.Server.Tool.Description(Depot.API.Ping.self, name: "is_up", "Answers whether the depot is up."),
                    ModelContextProtocol.Server.Tool.Description(Depot.Parcels.Retrieve.self, name: "look_up", "Reads one parcel by its id."),
                ])
                let tools = try await `ModelContextProtocol Interface Tests`.list(server)
                #expect(tools.map { String($0.name) } == ["is_up", "parcels_create", "parcels_look_up", "parcels_cancel", "parcels_labels"])
                let retrieved = try await `ModelContextProtocol Interface Tests`.call("parcels_look_up", #"{"id":"p-7"}"#, on: server)
                #expect(String(retrieved.structuredContent.label) == "books")
            }

            @Test
            func `An input that is no object is asked for as an object, and a description reaches into a dictionary`() throws {
                #expect(JSON.Shape.integer.input(described: [:]) == .object([("type", "object")]))
                let inner = JSON.Shape.object([JSON.Shape.Member(key: "size", shape: .integer, isRequired: false, description: nil)])
                let shape = JSON.Shape.object([JSON.Shape.Member(key: "boxes", shape: .dictionary(inner), isRequired: false, description: nil)])
                #expect(String(shape.input(described: ["boxes.size": "How large."]).properties.boxes.additionalProperties.properties.size.description) == "How large.")
            }

            @Test
            func `A member inside a union takes its description`() {
                let size = JSON.Shape.object([JSON.Shape.Member(key: "size", shape: .integer, isRequired: true, description: nil)])
                let shape = JSON.Shape.object([JSON.Shape.Member(key: "box", shape: .union([.choice(["none"]), size]), isRequired: true, description: nil)])
                let schema = shape.input(described: ["box.size": "How large."]).serialize()
                #expect(schema.contains(#"{"type":"integer","description":"How large."}"#))
            }

            @Test
            func `A member's description and a choice of values are in the schema`() throws {
                let shape = JSON.Shape.object([
                    JSON.Shape.Member(key: "size", shape: .choice(["small", "large"]), isRequired: true, description: "How large.")
                ])
                #expect(
                    shape.schema
                        == (try JSON.parse(
                            #"{"type":"object","properties":{"size":{"type":"string","enum":["small","large"],"description":"How large."}},"required":["size"]}"#
                        ))
                )
            }
        }
    }
#endif
