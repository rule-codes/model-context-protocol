import Model_Context_Protocol

extension ModelContextProtocol.Client {
    package static func pause(on clock: some Swift::Clock<Duration>) -> @Sendable (Duration) async -> Bool {
        { duration in
            do {
                try await clock.sleep(for: min(max(duration, .zero), .seconds(1_000_000_000)))
                return true
            } catch {
                return false
            }
        }
    }
}
