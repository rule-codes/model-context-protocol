#if ClientHTTP && HTTP
    import Clock_Concurrency

    struct Told: Swift::Clock {
        let base = Clock.Test()
        private let slept: AsyncStream<Duration>
        private let continuation: AsyncStream<Duration>.Continuation

        init() { (slept, continuation) = AsyncStream.makeStream(of: Duration.self) }
    }

    extension Told {
        var now: Clock.Test.Instant { base.now }

        var minimumResolution: Duration { base.minimumResolution }

        func sleep(until deadline: Clock.Test.Instant, tolerance: Duration?) async throws {
            continuation.yield(base.now.duration(to: deadline))
            try await base.sleep(until: deadline, tolerance: tolerance)
        }

        func pass(_ duration: Duration, advancing isAdvancing: Bool = true) async {
            for await wanted in slept where wanted == duration { break }
            if isAdvancing { await base.advance(by: duration) }
        }
    }
#endif
