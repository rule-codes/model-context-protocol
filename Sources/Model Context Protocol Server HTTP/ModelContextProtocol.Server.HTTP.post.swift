#if HTTP
    import Byte
    import HTTP_Server
    import IETF_RFC_8259
    import IETF_RFC_9110
    import JSON
    import JSON_RPC
    import Model_Context_Protocol
    import Model_Context_Protocol_Server

    extension ModelContextProtocol.Server.HTTP {
        func post(
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>,
            as form: Form
        ) async -> HTTP_Server::HTTP.Server.Answer {
            let line = String(decoding: request.content ?? [], as: UTF8.self)
            let message: IETF.RFC.`8259`.Value
            do throws(IETF.RFC.`8259`.Error) { message = try JSON.Decode.parse(line) } catch { message = .null }
            let id = message["id"].flatMap(JSON_RPC::JSONRPC.ID.init) ?? .null
            let named = request.headers[.protocolVersion].map { ModelContextProtocol.Version(rawValue: $0.text) }

            let isSelfContained =
                message["params"]?["_meta"]?[ModelContextProtocol.Meta.Key.protocolVersion] != nil
                || named.contains { !$0.initializes }
            if isSelfContained {
                if message["id"] != nil, let fault = Metadata(request).fault(in: message, for: server) {
                    return .whole(Self.refusal(id, fault))
                }
                return await exchange(line, in: named.first, isSelfContained: true, as: form)
            }

            let versions = server.versions
            if let version = named.first, !versions.contains(version) || named.count > 1 {
                do throws(JSON_RPC::JSONRPC.Error) {
                    return .whole(Self.refusal(id, try .unsupported(version, by: versions)))
                } catch {
                    return .whole(Self.refusal(id, error))
                }
            }
            guard let sessions else { return await exchange(line, in: named.first, isSelfContained: false, as: form) }
            if message["method"]?.string == ModelContextProtocol.Method.initialize.rawValue {
                return .whole(begin(line, request, sessions))
            }
            switch sessions.find(request) {
            case .failure(let missing): return .whole(Self.empty(missing.status))
            case .success(let session): return await exchange(line, in: session, as: form)
            }
        }

        static func refusal(
            _ id: JSON_RPC::JSONRPC.ID,
            _ error: JSON_RPC::JSONRPC.Error
        ) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            json(.badRequest, ModelContextProtocol.Server.Connection.line(JSON_RPC::JSONRPC.Response(id: id, result: .failure(error))))
        }

        private static func response(
            _ response: JSON_RPC::JSONRPC.Response?,
            isSelfContained: Bool
        ) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            guard let response else { return empty(.accepted) }
            var status = IETF.RFC.`9110`.Status.ok
            if isSelfContained, case .failure(let error) = response.result {
                switch error.code {
                case .methodNotFound: status = .notFound
                case .missingRequiredClientCapability: status = .badRequest
                default: break
                }
            }
            return json(status, ModelContextProtocol.Server.Connection.line(response))
        }
    }

    extension ModelContextProtocol.Server.HTTP {
        private func exchange(
            _ line: String,
            in version: ModelContextProtocol.Version?,
            isSelfContained: Bool,
            as form: Form
        ) async -> HTTP_Server::HTTP.Server.Answer {
            let events = Events()
            let connection = ModelContextProtocol.Server.Connection(
                to: instance,
                isLive: isSelfContained && form == .events,
                send: ModelContextProtocol.Server.Connection.unheard
            )
            let arrival = connection.accept(line, in: version) { if form == .events { events.append($0) } }
            switch arrival {
            case .nothing:
                connection.close()
                return .whole(Self.empty(.accepted))

            case .refused(let response):
                connection.close()
                return .whole(Self.json(.badRequest, ModelContextProtocol.Server.Connection.line(response)))

            case .answered(let response):
                connection.close()
                return .whole(Self.response(response, isSelfContained: isSelfContained))

            case .batch(let calls, var responses):
                for call in calls {
                    if let response = await call.answer() { responses.append(response) }
                }
                connection.close()
                return .whole(Self.json(.ok, ModelContextProtocol.Server.Connection.line(responses)))

            case .called(let call) where form != .events:
                let response = await call.answer()
                connection.close()
                return .whole(Self.response(response, isSelfContained: isSelfContained))

            case .called(let call):
                call.start { response in
                    events.finish(response)
                    connection.close()
                }
                let first = await events.first()
                let leave = { @Sendable in
                    call.exchange.cancel()
                    connection.close()
                }
                if case .messages = first, let reading = events.read(whenGone: leave) { return Self.streamed(reading) }
                leave()
                guard case .response(let response) = first else { return .whole(Self.empty(.accepted)) }
                return .whole(Self.response(response, isSelfContained: isSelfContained))
            }
        }
    }

    extension ModelContextProtocol.Server.HTTP {
        private func begin(
            _ line: String,
            _ request: IETF.RFC.`9110`.Message.Request<[Byte]>,
            _ sessions: Sessions
        ) -> IETF.RFC.`9110`.Message.Response<[Byte]> {
            let session = sessions.new(instance, for: request)
            guard case .answered(let response) = session.connection.accept(line, to: ModelContextProtocol.Server.Connection.unheard) else {
                session.close()
                return Self.empty(.badRequest)
            }
            guard case .success = response.result else {
                session.close()
                return Self.json(.badRequest, ModelContextProtocol.Server.Connection.line(response))
            }
            sessions.keep(session)
            var answer = Self.json(.ok, ModelContextProtocol.Server.Connection.line(response))
            answer.headers.append(
                IETF.RFC.`9110`.Field(name: .sessionID, value: IETF.RFC.`9110`.Field.Value(unchecked: session.name))
            )
            return answer
        }

        private func exchange(
            _ line: String,
            in session: Session,
            as form: Form
        ) async -> HTTP_Server::HTTP.Server.Answer {
            let events = session.open()
            let related = form == .events ? events : session.standing
            switch session.connection.accept(line, to: { related.append($0) }) {
            case .nothing:
                session.forget(events)
                return .whole(Self.empty(.accepted))

            case .refused(let response):
                session.forget(events)
                return .whole(Self.json(.badRequest, ModelContextProtocol.Server.Connection.line(response)))

            case .answered(let response):
                session.forget(events)
                return .whole(Self.response(response, isSelfContained: false))

            case .called(let call) where form == .events && call.mayTalk:
                if call.version >= .`2025-11-25` { events.append("") }
                call.start { events.finish($0) }
                return events.read().map(Self.streamed) ?? .whole(Self.empty(.accepted))

            case .called(let call):
                session.forget(events)
                return .whole(Self.response(await call.answer(), isSelfContained: false))

            case .batch(let calls, let refused):
                ModelContextProtocol.Server.Call.start(calls, after: refused) { responses in
                    events.finish(line: ModelContextProtocol.Server.Connection.line(responses))
                }
                if form == .events, let reading = events.read() { return Self.streamed(reading) }
                let last = await events.next(from: 0, for: nil)
                session.forget(events)
                return .whole(last.map { Self.json(.ok, $0.line) } ?? Self.empty(.accepted))
            }
        }
    }
#endif
