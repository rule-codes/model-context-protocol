# model-context-protocol

Use this package when you are writing a Model Context Protocol server that offers tools and you want the protocol's messages as Swift values.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/model-context-protocol", branch: "main")`
- `.product(name: "Model Context Protocol", package: "model-context-protocol")`
- `.product(name: "Model Context Protocol Server", package: "model-context-protocol")`
- `.product(name: "Model Context Protocol Server HTTP", package: "model-context-protocol")`
- `.product(name: "Model Context Protocol Interface", package: "model-context-protocol")`

## Products

- `Model Context Protocol` (library)
- `Model Context Protocol Server` (library)
- `Model Context Protocol Server HTTP` (library)
- `Model Context Protocol Interface` (library)

## Traits

- `HTTP`
- `Interface`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Model_Context_Protocol

- `ModelContextProtocol` (enum)
- `ModelContextProtocol.Capabilities` (struct)
- `ModelContextProtocol.Capabilities.Tools` (struct)
- `ModelContextProtocol.Content` (enum)
- `ModelContextProtocol.Implementation` (struct)
- `ModelContextProtocol.Initialize` (enum)
- `ModelContextProtocol.Initialize.Parameters` (struct)
- `ModelContextProtocol.Initialize.Result` (struct)
- `ModelContextProtocol.Method` (struct)
- `ModelContextProtocol.Tool` (struct)
- `ModelContextProtocol.Tool.Annotations` (struct)
- `ModelContextProtocol.Tool.Call` (struct)
- `ModelContextProtocol.Tool.Call.Result` (struct)
- `ModelContextProtocol.Tool.List` (enum)
- `ModelContextProtocol.Tool.List.Result` (struct)
- `ModelContextProtocol.Version` (struct)

### Model_Context_Protocol_Interface

- `ModelContextProtocol.Server.Tool.Description` (struct)
- `ModelContextProtocol.Server.Tool.Members` (protocol)
- `ModelContextProtocol.Server.Tool.Operations` (protocol)

### Model_Context_Protocol_Server

- `ModelContextProtocol.Server` (struct)
- `ModelContextProtocol.Server.Empty` (struct)
- `ModelContextProtocol.Server.Empty.Coder` (struct)
- `ModelContextProtocol.Server.Input` (protocol)
- `ModelContextProtocol.Server.Parameter` (struct)
- `ModelContextProtocol.Server.Schema` (enum)
- `ModelContextProtocol.Server.Tool` (struct)
- `ModelContextProtocol.Server.Tool.Environment` (enum)
- `ModelContextProtocol.Server.Tool.Outcome` (enum)

### Model_Context_Protocol_Server_HTTP

- `ModelContextProtocol.Server.Gate` (struct)
- `ModelContextProtocol.Server.HTTP` (struct)
