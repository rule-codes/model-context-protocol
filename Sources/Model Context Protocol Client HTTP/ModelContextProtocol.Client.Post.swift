#if ClientHTTP
    import Byte
    import HTTP
    import HTTP_Client
    import IETF_RFC_3986
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON
    import JSON_RPC
    import Model_Context_Protocol_Client
    import WHATWG_HTML
    import WHATWG_HTML_Server_Sent_Events

    extension ModelContextProtocol.Client {
        actor Post {
            let endpoint: IETF.RFC.`3986`.URI
            let client: HTTP.Client
            let sleep: @Sendable (Duration) async -> Bool
            nonisolated let inbox: AsyncStream<IETF.RFC.`8259`.Value>
            nonisolated let outbox: AsyncStream<IETF.RFC.`8259`.Value>.Continuation
            var version: ModelContextProtocol.Version?
            var session: IETF.RFC.`9110`.Field.Value?
            var mirrors: [String: [Mirror]] = [:]
            var listening: _Concurrency::Task<Void, Never>?

            init(endpoint: IETF.RFC.`3986`.URI, client: HTTP.Client, sleep: @escaping @Sendable (Duration) async -> Bool) {
                self.endpoint = endpoint
                self.client = client
                self.sleep = sleep
                (inbox, outbox) = ModelContextProtocol.Client.channel(of: IETF.RFC.`8259`.Value.self)
            }
        }
    }

    extension ModelContextProtocol.Client.Post {
        static let attempts = 5
        static let versionName = IETF.RFC.`9110`.Field.Name(unchecked: "MCP-Protocol-Version")
        static let sessionName = IETF.RFC.`9110`.Field.Name(unchecked: "Mcp-Session-Id")
        static let methodName = IETF.RFC.`9110`.Field.Name(unchecked: "Mcp-Method")
        static let nameName = IETF.RFC.`9110`.Field.Name(unchecked: "Mcp-Name")
        static let eventName = IETF.RFC.`9110`.Field.Name(unchecked: "Last-Event-ID")
        static let json = IETF.RFC.`9110`.Field.Value(unchecked: "application/json")
        static let events = IETF.RFC.`9110`.Field.Value(unchecked: "text/event-stream")
        static let both = IETF.RFC.`9110`.Field.Value(unchecked: "application/json, text/event-stream")

        nonisolated func receive() async -> IETF.RFC.`8259`.Value? {
            for await message in inbox { return message }
            return nil
        }

        func send(_ message: IETF.RFC.`8259`.Value) async throws(ModelContextProtocol.Client.Error) {
            let method = message["method"]?.string.map(ModelContextProtocol.Method.init(rawValue:))
            let named = message["params"]?["_meta"]?["io.modelcontextprotocol/protocolVersion"]?.string
            let modern = named.map(ModelContextProtocol.Version.init(rawValue:))
            if method == .cancelled, version?.initializes == false { return }
            if method == .initialize {
                version = nil
                session = nil
            } else if let modern {
                version = modern
            }
            let id = message["id"].flatMap(JSON_RPC::JSONRPC.ID.init)
            let awaited = method == nil ? nil : id
            let response = try await stream(request(message, method: method, modern: modern))
            if method == .initialize { begin(response.headers[Self.sessionName].first) }
            guard response.status.isSuccessful else { return try await refuse(response, awaited) }
            guard let awaited, let method else {
                if method == .initialized { listen() }
                return
            }
            guard Self.isStream(response) else {
                let message = try Self.parse(try await Self.whole(response.content))
                guard Self.answers(message, awaited) else {
                    throw .malformed(JSON_RPC::JSONRPC.Error(code: .invalidRequest, message: "The answer is not to this request"))
                }
                return deliver(message, to: method)
            }
            var reading = ModelContextProtocol.Client.Reading()
            try await read(response.content, of: method, awaiting: awaited, &reading)
            try await resume(&reading, of: method, awaiting: awaited)
        }

        func close() async {
            let listening = listening
            self.listening = nil
            let headers = session == nil ? nil : headers()
            session = nil
            outbox.finish()
            listening?.cancel()
            await listening?.value
            guard let headers else { return }
            do throws(HTTP.Client.Error) {
                _ = try await client.send(IETF.RFC.`9110`.Message.Request(method: .delete, target: .resource(endpoint), headers: headers))
            } catch {
                return
            }
        }
    }

    extension ModelContextProtocol.Client.Post {
        private func begin(_ session: IETF.RFC.`9110`.Field.Value?) { self.session = session }

        private func headers() -> IETF.RFC.`9110`.Message.Headers {
            var headers = IETF.RFC.`9110`.Message.Headers()
            if let version { headers.append(IETF.RFC.`9110`.Field(name: Self.versionName, value: .init(unchecked: version.description))) }
            if let session { headers.append(IETF.RFC.`9110`.Field(name: Self.sessionName, value: session)) }
            return headers
        }

        private func request(
            _ message: IETF.RFC.`8259`.Value,
            method: ModelContextProtocol.Method?,
            modern: ModelContextProtocol.Version?
        ) -> IETF.RFC.`9110`.Message.Request<[Byte]> {
            var headers = headers()
            headers.append(IETF.RFC.`9110`.Field(name: .contentType, value: Self.json))
            headers.append(IETF.RFC.`9110`.Field(name: .accept, value: Self.both))
            if modern != nil, let method, let text = message["method"]?.string {
                headers.append(IETF.RFC.`9110`.Field(name: Self.methodName, value: .init(unchecked: text)))
                let parameters = message["params"]
                let name = method == .resourcesRead ? parameters?["uri"]?.string : parameters?["name"]?.string
                if let name, [.toolsCall, .promptsGet, .resourcesRead].contains(method) {
                    headers.append(ModelContextProtocol.Client.Mirror.field(Self.nameName, name))
                }
                if method == .toolsCall, let name, let arguments = parameters?["arguments"] {
                    for mirror in mirrors[name] ?? [] {
                        if let field = mirror.field(in: arguments) { headers.append(field) }
                    }
                }
            }
            return IETF.RFC.`9110`.Message.Request(
                method: .post,
                target: .resource(endpoint),
                headers: headers,
                content: [Byte](utf8: JSON(message).serialize())
            )
        }

        nonisolated private func stream(
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>
        ) async throws(ModelContextProtocol.Client.Error) -> IETF.RFC.`9110`.Message.Response<HTTP.Client.Body> {
            do throws(HTTP.Client.Error) {
                return try await client.stream(request)
            } catch {
                throw Self.error(error)
            }
        }

        private static func error(_ error: HTTP.Client.Error) -> ModelContextProtocol.Client.Error {
            guard !_Concurrency::Task.isCancelled else { return .cancelled }
            return switch error {
            case .malformed: .malformed(JSON_RPC::JSONRPC.Error(code: .parseError, message: "The answer is not HTTP"))
            case .interrupted: .ended
            default: .unreachable
            }
        }

        private static func isStream(_ response: IETF.RFC.`9110`.Message.Response<HTTP.Client.Body>) -> Bool {
            response.headers[.contentType].first?.text.lowercased().hasPrefix("text/event-stream") == true
        }

        private static func whole(_ body: HTTP.Client.Body?) async throws(ModelContextProtocol.Client.Error) -> [Byte] {
            guard let body else { return [] }
            var bytes: [Byte] = []
            do throws(HTTP.Client.Error) {
                for try await chunk in body { bytes.append(contentsOf: chunk) }
            } catch {
                throw Self.error(error)
            }
            return bytes
        }

        private static func parse(_ bytes: [Byte]) throws(ModelContextProtocol.Client.Error) -> IETF.RFC.`8259`.Value {
            do throws(IETF.RFC.`8259`.Error) {
                return try IETF.RFC.`8259`.Decode.parse(bytes)
            } catch {
                throw .malformed(JSON_RPC::JSONRPC.Error(code: .parseError, message: "The answer is not JSON"))
            }
        }

        private func refuse(
            _ response: IETF.RFC.`9110`.Message.Response<HTTP.Client.Body>,
            _ awaited: JSON_RPC::JSONRPC.ID?
        ) async throws(ModelContextProtocol.Client.Error) {
            if response.status == .notFound, session != nil { throw .ended }
            if response.status == .unauthorized || response.status == .forbidden { throw .status(response.status.code) }
            let body = try await Self.whole(response.content)
            guard let error = Self.refusal(in: body) else { throw .status(response.status.code) }
            throw .refused(error)
        }

        private static func answers(_ message: IETF.RFC.`8259`.Value, _ id: JSON_RPC::JSONRPC.ID?) -> Bool {
            guard let id else { return false }
            if let batch = message.array { return batch.contains { $0.array == nil && answers($0, id) } }
            return message["method"] == nil && message["id"].flatMap(JSON_RPC::JSONRPC.ID.init) == id
        }

        private static func message(in data: String) -> IETF.RFC.`8259`.Value? {
            do throws(ModelContextProtocol.Client.Error) {
                return try parse([Byte](utf8: data))
            } catch {
                return nil
            }
        }

        private static func refusal(in body: [Byte]) -> JSON_RPC::JSONRPC.Error? {
            do throws(ModelContextProtocol.Client.Error) {
                return try parse(body)["error"].flatMap(JSON_RPC::JSONRPC.Error.init)
            } catch {
                return nil
            }
        }
    }

    extension ModelContextProtocol.Client.Post {
        private func deliver(_ message: IETF.RFC.`8259`.Value, to method: ModelContextProtocol.Method?) {
            var message = message
            if method == .initialize, let agreed = message["result"]?["protocolVersion"]?.string {
                version = ModelContextProtocol.Version(rawValue: agreed)
            }
            if method == .toolsList, version?.initializes == false { message = admitted(message) }
            outbox.yield(message)
        }

        private func admitted(_ message: IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value {
            guard var answer = message.object, var result = answer["result"]?.object, let tools = result["tools"]?.array else { return message }
            let known = tools.filter { tool in
                guard let name = tool["name"]?.string, let schema = tool["inputSchema"] else { return true }
                mirrors[name] = ModelContextProtocol.Client.Mirror.all(of: schema)
                return mirrors[name] != nil
            }
            result["tools"] = .array(IETF.RFC.`8259`.Array(Array(known)))
            answer["result"] = .object(result)
            return .object(answer)
        }

        private func read(
            _ body: HTTP.Client.Body?,
            of method: ModelContextProtocol.Method?,
            awaiting id: JSON_RPC::JSONRPC.ID?,
            _ reading: inout ModelContextProtocol.Client.Reading
        ) async throws(ModelContextProtocol.Client.Error) {
            guard let body else { return }
            var parser = WHATWG.HTML.Event.Stream.Parser()
            reading.isFruitful = false
            do throws(HTTP.Client.Error) {
                for try await chunk in body {
                    for event in parser.parse(chunk.map(\.bitPattern)) {
                        reading.isFruitful = true
                        reading.last = parser.lastEventID?.description ?? reading.last
                        guard let data = event.data, !data.isEmpty else { continue }
                        let message = Self.message(in: data)
                        guard let message else { continue }
                        let isAnswer = Self.answers(message, id)
                        deliver(message, to: isAnswer ? method : nil)
                        reading.isAnswered = reading.isAnswered || isAnswer
                    }
                    if let wait = parser.reconnectionTime { reading.wait = .milliseconds(Int(clamping: wait)) }
                    if reading.isAnswered { return }
                }
            } catch {
                if _Concurrency::Task.isCancelled { throw .cancelled }
            }
            if _Concurrency::Task.isCancelled { throw .cancelled }
        }

        private func resume(
            _ reading: inout ModelContextProtocol.Client.Reading,
            of method: ModelContextProtocol.Method?,
            awaiting id: JSON_RPC::JSONRPC.ID?
        ) async throws(ModelContextProtocol.Client.Error) {
            var fruitless = 0
            while !reading.isAnswered {
                guard version?.initializes == true, id == nil || reading.last != nil, fruitless < Self.attempts else { throw .ended }
                guard await sleep(reading.wait) else { throw .cancelled }
                var headers = headers()
                headers.append(IETF.RFC.`9110`.Field(name: .accept, value: Self.events))
                if let last = reading.last { headers.append(IETF.RFC.`9110`.Field(name: Self.eventName, value: .init(unchecked: last))) }
                let request = IETF.RFC.`9110`.Message.Request<[Byte]>(method: .get, target: .resource(endpoint), headers: headers)
                do throws(ModelContextProtocol.Client.Error) {
                    let response = try await stream(request)
                    guard response.status.isSuccessful, Self.isStream(response) else { throw .status(response.status.code) }
                    try await read(response.content, of: method, awaiting: id, &reading)
                } catch {
                    guard error == .unreachable || error == .ended else { throw error }
                    reading.isFruitful = false
                }
                fruitless = reading.isFruitful ? 0 : fruitless + 1
            }
        }

        private func listen() {
            guard listening == nil else { return }
            listening = _Concurrency::Task {
                var reading = ModelContextProtocol.Client.Reading(wait: .zero)
                do throws(ModelContextProtocol.Client.Error) {
                    try await self.resume(&reading, of: nil, awaiting: nil)
                } catch {
                    return
                }
            }
        }
    }
#endif
