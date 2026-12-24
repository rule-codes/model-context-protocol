#if ClientHTTP
    public import HTTP
    public import HTTP_Client
    public import IETF_RFC_3986
    public import Model_Context_Protocol_Client

    extension ModelContextProtocol.Client.Transport {
        public static func http(
            _ endpoint: IETF.RFC.`3986`.URI,
            over client: HTTP.Client,
            clock: some Swift::Clock<Duration> = ContinuousClock()
        ) -> Self {
            let post = ModelContextProtocol.Client.Post(endpoint: endpoint, client: client) { duration in
                do {
                    try await clock.sleep(for: duration)
                    return true
                } catch {
                    return false
                }
            }
            return Self(
                send: { message throws(ModelContextProtocol.Client.Error) in try await post.send(message) },
                receive: { () throws(ModelContextProtocol.Client.Error) in await post.receive() },
                close: { await post.close() }
            )
        }
    }
#endif
