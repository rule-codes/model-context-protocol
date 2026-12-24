#if ClientAuthorization
    import Byte
    import HTTP
    import HTTP_Client
    import IETF_RFC_6750
    import IETF_RFC_9110
    import Model_Context_Protocol_Client

    extension ModelContextProtocol.Client {
        struct Demand: Sendable {
            let response: IETF.RFC.`9110`.Message.Response<[Byte]>
            let scope: String?
        }
    }

    extension ModelContextProtocol.Client.Demand {
        init?(_ response: IETF.RFC.`9110`.Message.Response<HTTP.Client.Body>) {
            let challenge = response.headers[.wwwAuthenticate].lazy.compactMap { Self.challenge(in: $0.text) }.first
            guard response.status == .unauthorized || (response.status == .forbidden && challenge?.error == .insufficientScope) else {
                return nil
            }
            self.init(
                response: IETF.RFC.`9110`.Message.Response(status: response.status, headers: response.headers),
                scope: challenge?.scope
            )
        }

        private static func challenge(in text: String) -> IETF.RFC.`6750`.Bearer.Challenge? {
            do throws(IETF.RFC.`6750`.Bearer.Error) {
                return try IETF.RFC.`6750`.Bearer.Challenge.parse(from: text)
            } catch {
                return nil
            }
        }
    }
#endif
