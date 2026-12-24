#if ClientProcess && !os(Windows)
    public import Cardinal
    public import Model_Context_Protocol_Client
    public import Process

    extension ModelContextProtocol.Client.Transport {
        public static func process(
            _ configuration: Process.Spawn.Configuration,
            size: Cardinal = 67_108_864,
            clock: some Swift::Clock<Duration> = ContinuousClock()
        ) -> Self {
            let child = ModelContextProtocol.Client.Child(configuration, size: size) { duration in
                do {
                    try await clock.sleep(for: duration)
                    return true
                } catch {
                    return false
                }
            }
            return Self(
                send: { message throws(ModelContextProtocol.Client.Error) in try await child.send(message) },
                receive: { () throws(ModelContextProtocol.Client.Error) in try await child.receive() },
                close: { await child.close() }
            )
        }
    }
#endif
