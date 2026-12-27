import IETF_RFC_3339
import IETF_RFC_3986
import IETF_RFC_6838
import IETF_RFC_8259
import JSON_RPC
import Model_Context_Protocol
import Testing

@Suite
struct `ModelContextProtocol.Version Tests` {

    typealias MCP = ModelContextProtocol
    typealias Value = IETF.RFC.`8259`.Value

    @Test(arguments: ModelContextProtocol.Version.all)
    func `each published example reads and writes back and fits the published schema`(
        version: ModelContextProtocol.Version
    ) throws {
        let definitions = try Specification.definitions(version)
        let examples = try #require(try Specification.fixture("\(version.rawValue).examples.json").array)
        var read = 0
        for example in examples {
            let message = try #require(example["message"])
            let origin = "\(example["file"]?.string ?? "") \(example["type"]?.string ?? "")"
            let trip: Specification.Trip
            let definition: String
            if let type = example["type"]?.string {
                trip = try #require(Specification.definitionsTrips[type], "no type for \(type)")
                definition = type
            } else if let method = message["method"]?.string {
                if message["id"] != nil, let request = Specification.requests[method] {
                    (trip, definition) = (request.request, request.definition)
                } else {
                    let notification = try #require(Specification.notifications[method], "no type for \(method)")
                    (trip, definition) = (notification.trip, notification.definition)
                }
            } else if message["error"] != nil {
                (trip, definition) = (
                    Specification.node(MCP.Failure.self),
                    definitions["JSONRPCErrorResponse"] == nil ? "JSONRPCError" : "JSONRPCErrorResponse"
                )
            } else {
                let method = try #require(example["method"]?.string, "a response to no request in \(origin)")
                let request = try #require(Specification.requests[method], "no type for \(method)")
                (trip, definition) = (request.response, request.answer)
            }
            let written: Value
            do throws(any Swift.Error) {
                written = try trip(message, version)
            } catch {
                Issue.record("\(origin) \(message): \(error)")
                continue
            }
            read += 1
            var expected = message
            if example["type"]?.string == "ListRootsRequest", var object = message.object {
                object["id"] = nil
                expected = .object(object)
            }
            var compared = written
            if let result = message["result"]?.object, result["ttlMs"] == nil, var object = written.object,
                var answer = object["result"]?.object
            {
                if result["ttlMs"] == nil { answer["ttlMs"] = nil }
                if result["cacheScope"] == nil { answer["cacheScope"] = nil }
                object["result"] = .object(answer)
                compared = .object(object)
            }
            #expect(Specification.same(expected, compared), "\(origin): \(message) became \(written)")
            let schema = try #require(definitions[definition], "no definition \(definition)")
            let isResponse = example["type"] == nil && message["result"] != nil
            let judged = isResponse ? written["result"] ?? written : written
            let original = isResponse ? message["result"] ?? message : message
            if Specification.faults(original, against: schema, in: definitions).isEmpty {
                let faults = Specification.faults(judged, against: schema, in: definitions)
                #expect(faults.isEmpty, "\(origin): \(written): \(faults)")
            }
        }
        #expect(read > 0)
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `a revision has the methods its schema names`(version: ModelContextProtocol.Version) throws {
        var named: Set<String> = []
        for definition in try Specification.definitions(version) {
            if let method = definition.value["properties"]?["method"]?["const"]?.string { named.insert(method) }
        }
        let known = Set(Specification.requests.keys).union(Specification.notifications.keys)
        var sent = known.filter { MCP.Method(rawValue: $0).revisions?.contains(version) == true }
        if !version.initializes {
            sent.formUnion(["sampling/createMessage", "roots/list", "elicitation/create"])
        }
        #expect(sent.sorted() == named.sorted())
    }

    static func refused<T>(_ body: () throws -> T) -> Bool {
        do throws(any Swift.Error) {
            _ = try body()
            return false
        } catch {
            return true
        }
    }

    @Test(arguments: ModelContextProtocol.Version.all)
    func `a request or a notification is refused in a revision without its method`(
        version: ModelContextProtocol.Version
    ) throws {
        for (method, request) in Specification.requests
        where MCP.Method(rawValue: method).revisions?.contains(version) != true {
            let message: Value = ["jsonrpc": "2.0", "id": 1, "method": .string(method), "params": [:]]
            let read = request.request
            #expect(throws: JSONRPC.Error(code: .methodNotFound, message: "Method not found"), "\(method)") {
                try read(message, version)
            }
        }
        for (method, notification) in Specification.notifications
        where MCP.Method(rawValue: method).revisions?.contains(version) != true {
            let message: Value = ["jsonrpc": "2.0", "method": .string(method), "params": [:]]
            let trip = notification.trip
            #expect(Self.refused { try trip(message, version) }, "\(method)")
        }
    }

    @Test
    func `content that a revision does not have is refused`() throws {
        let audio = MCP.Content.audio(MCP.Content.Media(data: "AA==", mimeType: try IETF.RFC.`6838`.MediaType("audio/wav")))
        #expect(Self.refused { try audio.value(in: "2024-11-05") })
        #expect(!Self.refused { try audio.value(in: "2025-03-26") })
        let link = MCP.Content.resourceLink(MCP.Resource(uri: IETF.RFC.`3986`.URI(unchecked: "file:///a"), name: "a"))
        #expect(Self.refused { try link.value(in: "2025-03-26") })
        #expect(!Self.refused { try link.value(in: "2025-06-18") })
        let date = try IETF.RFC.`3339`.DateTime("2025-01-01T00:00:00Z")
        let task = MCP.Task(id: "1", status: .working, createdAt: date, lastUpdatedAt: date)
        #expect(Self.refused { try task.value(in: "2026-07-28") })
        #expect(Self.refused { try MCP.Batch(messages: [[:]]).value(in: "2025-06-18") })
    }

    @Test
    func `members a type does not name are kept`() throws {
        let value: Value = ["name": "t", "inputSchema": ["type": "object"], "x-mine": [1, 2]]
        for version in MCP.Version.all {
            #expect(Specification.same(try MCP.Tool(value, in: version).value(in: version), value))
        }
    }

    @Test
    func `a member newer than the revision is left out`() throws {
        let tool = MCP.Tool(name: "t", title: "T", inputSchema: ["type": "object"], outputSchema: ["type": "object"])
        #expect(
            Specification.same(try tool.value(in: "2025-03-26"), ["name": "t", "inputSchema": ["type": "object"]])
        )
    }

    @Test
    func `from 2026-07-28 a request states its revision and the client's capabilities`() throws {
        let id = JSONRPC.ID.string("1")
        #expect(Self.refused { try MCP.Tool.List().request(id: id, in: "2026-07-28") })
        let list = MCP.Tool.List(meta: MCP.Meta(clientCapabilities: MCP.Capabilities.Client()))
        let request = try list.request(id: id, in: "2026-07-28")
        #expect(try MCP.Tool.List(request, in: "2026-07-28").meta?.protocolVersion == "2026-07-28")
        #expect(try MCP.Tool.List().request(id: id, in: "2025-11-25").params == nil)
    }

    @Test
    func `tasks of 2025-11-25 fit its schema`() throws {
        let definitions = try Specification.definitions("2025-11-25")
        let date = try IETF.RFC.`3339`.DateTime("2025-01-01T00:00:00Z")
        let task = MCP.Task(id: "1", status: .inputRequired, createdAt: date, lastUpdatedAt: date)
        let written: [(String, Value)] = [
            ("Task", try task.value(in: "2025-11-25")),
            ("TaskStatusNotification", try MCP.Task.Changed(task: task).notification(in: "2025-11-25").value),
            ("CreateTaskResult", try MCP.Task.Created(task: task).value(in: "2025-11-25")),
            ("ListTasksResult", try MCP.Task.List.Result(tasks: [task]).value(in: "2025-11-25")),
        ]
        for (name, value) in written {
            let schema = try #require(definitions[name])
            #expect(Specification.faults(value, against: schema, in: definitions) == [], "\(name): \(value)")
        }
    }

    @Test
    func `the errors of the protocol carry their data`() throws {
        let unsupported = MCP.Version.Unsupported(supported: MCP.Version.all, requested: "1999-01-01")
        #expect(try MCP.Version.Unsupported(unsupported.value(in: "2026-07-28"), in: "2026-07-28") == unsupported)
        let missing = MCP.Capabilities.Missing(requiredCapabilities: MCP.Capabilities.Client(sampling: .init()))
        #expect(try MCP.Capabilities.Missing(missing.value(in: "2026-07-28"), in: "2026-07-28") == missing)
    }
}
