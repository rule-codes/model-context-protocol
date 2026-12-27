#if Stream
    import Byte
    public import Cardinal
    import Iterator
    import Model_Context_Protocol
    public import Model_Context_Protocol_Server
    public import Stream

    extension ModelContextProtocol.Server.Instance {
        public func serve<Reader: Stream::Stream.Reader & Sendable & ~Copyable, Writer: Stream::Stream.Writer & ~Copyable>(
            _ client: consuming Stream::Stream.Duplex<Reader, Writer>,
            longest limit: Cardinal = 16_777_216
        ) async throws(Stream::Stream.Messages<Reader, Stream::Stream.Lines<String, Never>>.Failure)
        where Reader.End == Void, Writer.End == Void {
            let (lines, feed) = AsyncStream<String>.makeStream()
            let connection = ModelContextProtocol.Server.Connection(to: self) { feed.yield($0) }
            let (read, ()) = await Stream::Stream.Duplex(reader: Kept(client.reader), writer: client.writer).concurrently(
                reading: { kept in
                    let read = await Self.read(kept.take(), limit, into: connection)
                    if _Concurrency::Task.isCancelled { connection.close() } else { await connection.finish() }
                    feed.finish()
                    return read
                },
                writing: { writer in
                    if await !Self.write(lines, to: writer) { connection.close() }
                }
            )
            try read.get()
        }

        private static func read<Reader: Stream::Stream.Reader & ~Copyable>(
            _ reader: consuming Reader?,
            _ limit: Cardinal,
            into connection: ModelContextProtocol.Server.Connection
        ) async -> Result<Void, Stream::Stream.Messages<Reader, Stream::Stream.Lines<String, Never>>.Failure>
        where Reader.End == Void {
            guard let reader else { return .success(()) }
            guard limit > .zero else {
                await reader.close()
                return .failure(.limit)
            }
            let texts = Stream::Stream.Lines<String, Never> { line in
                var bytes: [UInt8] = []
                bytes.reserveCapacity(line.count)
                for index in line.indices { bytes.append(line[index].bitPattern) }
                return String(decoding: bytes, as: UTF8.self)
            }
            var messages = Stream::Stream.Messages(reader, texts, limit: limit)
            do throws(Stream::Stream.Messages<Reader, Stream::Stream.Lines<String, Never>>.Failure) {
                while let line = try await messages.next() { connection.receive(line.get()) }
                await messages.surrender().close()
                return .success(())
            } catch {
                await messages.surrender().close()
                return .failure(error)
            }
        }

        private static func write<Writer: Stream::Stream.Writer & ~Copyable>(
            _ lines: AsyncStream<String>,
            to writer: consuming Writer
        ) async -> Bool where Writer.End == Void {
            var writer = writer
            do throws(Writer.Failure) {
                for await line in lines { try await writer.write([Byte](utf8: line + "\n").span) }
                try await writer.finish()
                return true
            } catch {
                return false
            }
        }
    }
#endif
