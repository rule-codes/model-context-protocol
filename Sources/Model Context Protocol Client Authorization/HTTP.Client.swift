#if ClientAuthorization
    public import HTTP
    public import HTTP_Client
    public import Model_Context_Protocol_Client
    import OAuth

    extension HTTP.Client {
        public func authorized<Store>(by authorization: ModelContextProtocol.Client.Authorization<Store>) -> Self {
            authorized(wrapping: { client in
                Self(
                    streaming: HTTP.Client.Streaming { request throws(HTTP.Client.Error) in
                        try await authorization.response(to: request, over: client)
                    }
                )
            })
        }
    }
#endif
