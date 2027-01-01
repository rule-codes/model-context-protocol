#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Interface
    import JSON
    import Model_Context_Protocol_Interface
    import Model_Context_Protocol_Server
    import Testing

    enum Fixture {
        protocol Empty { init() }

        @Interface(inputConformances: ["Swift.Sendable"])
        struct Inner: Inner.Interface, Sendable {
            protocol Interface {
                func ping() async -> Bool
            }
        }

        @Interface(inputConformances: ["Swift.Sendable"])
        struct API: API.Interface, Sendable {
            protocol Interface {
                var inner: Fixture.Inner { get }
                func ping() async -> Bool
            }
        }

        static let api = Fixture.API(ping: { _ in true }, inner: Fixture.Inner(ping: { _ in true }))
    }

    extension Fixture {
        struct Coder<Value>: JSON.Coding where Value: Fixture.Empty {
            typealias Input = JSON.Span.Stream
            typealias Output = Value
            typealias Failure = JSON.Error

            func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Value {
                try input.skip()
                return Value()
            }

            func serialize(_ output: borrowing Value, into buffer: inout Buffer) throws(JSON.Error) {
                JSON.Encode.encode(JSON.object([]).value, into: &buffer)
            }

            var shape: JSON.Shape { .object([]) }
        }
    }

    extension Fixture.API.Ping.Input: Fixture.Empty, JSON.Coded {
        static var coder: Fixture.Coder<Self> { Fixture.Coder() }
    }

    extension Fixture.Inner.Ping.Input: Fixture.Empty, JSON.Coded {
        static var coder: Fixture.Coder<Self> { Fixture.Coder() }
    }

    extension Allocations {
        @Test
        func `a tool of an operation builds its schema, its name and its call`() {
            Self.record("ModelContextProtocol.Server.Tool.init(_:of:at:descriptions:)", expected: 12) {
                Benchmark.consume(ModelContextProtocol.Server.Tool(Fixture.API.Ping.self, of: Fixture.api, at: .root))
            }
            Self.record("ModelContextProtocol.Server.Tool.init(_:of:_:)", expected: 12) {
                Benchmark.consume(ModelContextProtocol.Server.Tool(Fixture.API.Ping.self, of: Fixture.api))
            }
        }

        @Test
        func `a description keeps its fields`() {
            Self.record("ModelContextProtocol.Server.Tool.Description.init(_:under:name:prefix:environment:members:_:)", expected: 0) {
                Benchmark.consume(ModelContextProtocol.Server.Tool.Description(Fixture.API.Ping.self, "a"))
            }
        }

        @Test
        func `the tools of an implementation are those of its operations and its members`() {
            Self.record("ModelContextProtocol.Server.Tool.tools(of:descriptions:)", expected: 34) {
                Benchmark.consume(ModelContextProtocol.Server.Tool.tools(of: Fixture.api))
            }
            Self.record("Interface::Interface.Cons.tools(of:at:descriptions:)", expected: 13) {
                Benchmark.consume(
                    Fixture.API.Structure.Operations.tools(of: Fixture.api, at: .root, descriptions: [])
                )
            }
            Self.record("Interface::Interface.Empty.tools(of:at:descriptions:)", expected: 4) {
                Benchmark.consume(Interface.Empty<Fixture.API>.tools(of: Fixture.api, at: .root, descriptions: []))
            }
            Self.record("Interface::Interface.Empty.tools(of:below:descriptions:)", expected: 4) {
                Benchmark.consume(Interface.Empty<Fixture.API>.tools(of: Fixture.api, below: .root, descriptions: []))
            }
            Self.record("Interface::Interface.Cons.tools(of:below:descriptions:)", expected: 20) {
                Benchmark.consume(
                    Fixture.API.Structure.Members.tools(of: Fixture.api, below: .root, descriptions: [])
                )
            }
        }
    }
#endif
