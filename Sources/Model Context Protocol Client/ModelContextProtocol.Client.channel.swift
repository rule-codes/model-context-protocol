import Model_Context_Protocol

extension ModelContextProtocol.Client {
    package static func channel<Element: Sendable>(
        of _: Element.Type
    ) -> (stream: AsyncStream<Element>, continuation: AsyncStream<Element>.Continuation) {
        AsyncStream.makeStream(of: Element.self)
    }
}
