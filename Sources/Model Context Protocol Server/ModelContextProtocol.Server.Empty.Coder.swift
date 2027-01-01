public import JSON

extension ModelContextProtocol.Server.Empty {
    @frozen
    public struct Coder {
        @inlinable
        public init() {}
    }
}

extension ModelContextProtocol.Server.Empty.Coder: JSON.Coding {
    public typealias Input = JSON.Span.Stream
    public typealias Output = ModelContextProtocol.Server.Empty
    public typealias Failure = JSON.Error

    @inlinable
    public var shape: JSON.Shape { .object([]) }

    @inlinable
    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> ModelContextProtocol.Server.Empty {
        try input.skip()
        return ModelContextProtocol.Server.Empty()
    }

    @inlinable
    public func serialize(_ output: borrowing ModelContextProtocol.Server.Empty, into buffer: inout Buffer) throws(JSON.Error) {
        JSON.Encode.encode(JSON.object([]).value, into: &buffer)
    }
}

extension ModelContextProtocol.Server.Empty.Coder: Swift.Equatable {}
extension ModelContextProtocol.Server.Empty.Coder: Swift.Hashable {}
