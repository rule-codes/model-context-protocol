#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Model_Context_Protocol_Client
    import Model_Context_Protocol_Client_Process
    import Process
    import Testing

    extension Allocations {
        @Test
        func `a transport over a process holds its child and its three calls`() {
            let configuration = Process.Spawn.Configuration(executable: "a")
            Self.record("ModelContextProtocol.Client.Transport.process(_:size:clock:)", expected: 6) {
                Benchmark.consume(ModelContextProtocol.Client.Transport.process(configuration))
            }
        }
    }
#endif
