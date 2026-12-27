#if ClientProcess && !os(Windows)
    import Byte
    import Cardinal
    import IETF_RFC_8259
    import JSON
    import Kernel
    import Kernel_Event
    import Model_Context_Protocol_Client
    import Process
    import Stream
    import Thread_Event_Stream

    extension ModelContextProtocol.Client {
        actor Child {
            let configuration: Process.Spawn.Configuration
            let size: Cardinal
            let sleep: @Sendable (Duration) async -> Bool
            nonisolated let inbox: AsyncStream<IETF.RFC.`8259`.Value>
            nonisolated let outbox: AsyncStream<IETF.RFC.`8259`.Value>.Continuation
            nonisolated let lines: AsyncStream<[Byte]>
            nonisolated let input: AsyncStream<[Byte]>.Continuation
            var running: _Concurrency::Task<Void, Never>?
            var failure: ModelContextProtocol.Client.Error?
            var isClosed = false

            init(
                _ configuration: Process.Spawn.Configuration,
                size: Cardinal,
                sleep: @escaping @Sendable (Duration) async -> Bool
            ) {
                self.configuration = configuration
                self.size = size
                self.sleep = sleep
                (inbox, outbox) = ModelContextProtocol.Client.channel(of: IETF.RFC.`8259`.Value.self)
                (lines, input) = ModelContextProtocol.Client.channel(of: [Byte].self)
            }
        }
    }

    extension ModelContextProtocol.Client.Child {
        nonisolated func receive() async throws(ModelContextProtocol.Client.Error) -> IETF.RFC.`8259`.Value? {
            for await message in inbox { return message }
            if let failure = await failure { throw failure }
            return nil
        }

        func send(_ message: IETF.RFC.`8259`.Value) throws(ModelContextProtocol.Client.Error) {
            if let failure { throw failure }
            guard !isClosed else { throw .ended }
            if running == nil { running = _Concurrency::Task { await self.run() } }
            var line = [Byte](utf8: JSON(message).serialize())
            line.append(Byte(bitPattern: 0x0A))
            guard case .enqueued = input.yield(line) else { throw .ended }
        }

        func close() async {
            isClosed = true
            input.finish()
            guard let running else { return outbox.finish() }
            let patience = _Concurrency::Task { [sleep, grace = configuration.grace] in
                if await sleep(grace) { running.cancel() }
            }
            await running.value
            patience.cancel()
            await patience.value
        }
    }

    extension ModelContextProtocol.Client.Child {
        private func run() async {
            defer {
                input.finish()
                outbox.finish()
            }
            do {
                let events = try Kernel.Event.Actor.shared()
                let incoming = try Kernel.Pipe.pipe()
                let outgoing = try Kernel.Pipe.pipe()
                let stdin = incoming.underlying
                let stdout = outgoing.underlying
                let served = Process.Spawn.Configuration(
                    executable: configuration.executable,
                    arguments: configuration.arguments,
                    environment: configuration.environment,
                    stdin: .descriptor(.init(stdin.first)),
                    stdout: .descriptor(.init(stdout.second)),
                    stderr: configuration.stderr,
                    directory: configuration.directory,
                    grace: configuration.grace,
                    group: configuration.group
                )
                let writer = try await Kernel.Descriptor.Writer(stdin.second, on: events)
                let reader = try await Kernel.Descriptor.Reader(stdout.first, on: events)
                let ends = ModelContextProtocol.Client.Ends(reader: reader, writer: writer)
                async let said: Void = say(through: ends)
                async let heard: Void = hear(through: ends)
                let output = await Self.output(of: served)
                _ = consume stdin.first
                _ = consume stdout.second
                input.finish()
                if !output { failure = .unreachable }
                await said
                await heard
            } catch {
                failure = .unreachable
            }
        }

        nonisolated private static func output(of configuration: Process.Spawn.Configuration) async -> Bool {
            do throws(Process.Error) {
                _ = try await Process.Spawn.output(of: configuration)
                return true
            } catch {
                return error == .cancelled
            }
        }

        nonisolated private func say(through ends: ModelContextProtocol.Client.Ends) async {
            guard var writer = ends.takeWriter() else { return }
            do throws(Kernel.Event.Failure) {
                for await line in lines { try await writer.write(line.span) }
            } catch {
                input.finish()
            }
            await writer.close()
        }

        nonisolated private func hear(through ends: ModelContextProtocol.Client.Ends) async {
            guard let reader = ends.takeReader() else { return }
            guard size > .zero else { return input.finish() }
            let decoder = Stream::Stream.Lines { (line: Span<Byte>) throws(IETF.RFC.`8259`.Error) in
                try IETF.RFC.`8259`.Decode.parse(line)
            }
            var messages = Stream::Stream.Messages(reader, decoder, limit: size)
            do {
                while let line = try await messages.next() {
                    if case .success(let message) = line { outbox.yield(message) }
                }
            } catch {
                input.finish()
            }
        }
    }
#endif
