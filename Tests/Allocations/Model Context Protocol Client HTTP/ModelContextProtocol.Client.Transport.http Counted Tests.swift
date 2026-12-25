#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import HTTP
    import HTTP_Client
    import IETF_RFC_3986
    import IETF_RFC_9110
    import Model_Context_Protocol_Client
    import Model_Context_Protocol_Client_HTTP
    import Testing

    extension Allocations {
        @Test
        func `a transport over HTTP holds its post and its three calls`() {
            let endpoint = IETF.RFC.`3986`.URI(unchecked: "a")
            let streamed = IETF.RFC.`9110`.Message.Response<HTTP.Client.Body>(status: .`continue`)
            let answered = IETF.RFC.`9110`.Message.Response<[Byte]>(status: .`continue`)
            let client = HTTP.Client(send: { _ in answered }, streaming: HTTP.Client.Streaming(send: { _ in streamed }))
            Self.record("ModelContextProtocol.Client.Transport.http(_:over:clock:)", expected: 4) {
                Benchmark.consume(ModelContextProtocol.Client.Transport.http(endpoint, over: client))
            }
        }
    }
#endif
