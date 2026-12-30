# model-context-protocol

Use this package when you are writing a Model Context Protocol server that offers tools and you want the protocol's messages as Swift values.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/model-context-protocol", branch: "main")`
- `.product(name: "Model Context Protocol", package: "model-context-protocol")`
- `.product(name: "Model Context Protocol Server", package: "model-context-protocol")`
- `.product(name: "Model Context Protocol Server HTTP", package: "model-context-protocol")`, which needs `traits: ["HTTP"]` on the `.package` line
- `.product(name: "Model Context Protocol Client", package: "model-context-protocol")`
- `.product(name: "Model Context Protocol Client HTTP", package: "model-context-protocol")`, which needs `traits: ["ClientHTTP"]` on the `.package` line
- `.product(name: "Model Context Protocol Client Process", package: "model-context-protocol")`, which needs `traits: ["ClientProcess"]` on the `.package` line
- `.product(name: "Model Context Protocol Client Authorization", package: "model-context-protocol")`, which needs `traits: ["ClientAuthorization"]` on the `.package` line
- `.product(name: "Model Context Protocol Server Stream", package: "model-context-protocol")`, which needs `traits: ["Stream"]` on the `.package` line
- `.product(name: "Model Context Protocol Interface", package: "model-context-protocol")`, which needs `traits: ["Interface"]` on the `.package` line

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Model Context Protocol` (library)
- `Model Context Protocol Server` (library)
- `Model Context Protocol Server HTTP` (library)
- `Model Context Protocol Client` (library)
- `Model Context Protocol Client HTTP` (library)
- `Model Context Protocol Client Process` (library)
- `Model Context Protocol Client Authorization` (library)
- `Model Context Protocol Server Stream` (library)
- `Model Context Protocol Interface` (library)

## Traits

- `HTTP`
- `ClientHTTP`
- `ClientProcess`
- `ClientAuthorization`
- `Stream`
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
- `ModelContextProtocol.Annotations` (struct)
- `ModelContextProtocol.Batch` (struct)
- `ModelContextProtocol.Cache` (struct)
- `ModelContextProtocol.Cache.Scope` (enum)
- `ModelContextProtocol.Cancellation` (struct)
- `ModelContextProtocol.Capabilities` (enum)
- `ModelContextProtocol.Capabilities.Client` (struct)
- `ModelContextProtocol.Capabilities.Elicitation` (struct)
- `ModelContextProtocol.Capabilities.Missing` (struct)
- `ModelContextProtocol.Capabilities.Prompts` (struct)
- `ModelContextProtocol.Capabilities.Resources` (struct)
- `ModelContextProtocol.Capabilities.Roots` (struct)
- `ModelContextProtocol.Capabilities.Sampling` (struct)
- `ModelContextProtocol.Capabilities.Server` (struct)
- `ModelContextProtocol.Capabilities.Tools` (struct)
- `ModelContextProtocol.Completion` (struct)
- `ModelContextProtocol.Completion.Answer` (typealias)
- `ModelContextProtocol.Completion.Argument` (struct)
- `ModelContextProtocol.Completion.Context` (struct)
- `ModelContextProtocol.Completion.Reference` (enum)
- `ModelContextProtocol.Completion.Result` (struct)
- `ModelContextProtocol.Completion.Values` (struct)
- `ModelContextProtocol.Content` (enum)
- `ModelContextProtocol.Content.Embedded` (struct)
- `ModelContextProtocol.Content.Media` (struct)
- `ModelContextProtocol.Content.Text` (struct)
- `ModelContextProtocol.Discover` (struct)
- `ModelContextProtocol.Discover.Answer` (typealias)
- `ModelContextProtocol.Discover.Result` (struct)
- `ModelContextProtocol.Elicitation` (enum)
- `ModelContextProtocol.Elicitation.Action` (enum)
- `ModelContextProtocol.Elicitation.Complete` (struct)
- `ModelContextProtocol.Elicitation.Create` (struct)
- `ModelContextProtocol.Elicitation.Create.Answer` (typealias)
- `ModelContextProtocol.Elicitation.Create.Mode` (enum)
- `ModelContextProtocol.Elicitation.Create.Result` (struct)
- `ModelContextProtocol.Elicitation.Format` (enum)
- `ModelContextProtocol.Elicitation.Option` (struct)
- `ModelContextProtocol.Elicitation.Options` (enum)
- `ModelContextProtocol.Elicitation.Property` (struct)
- `ModelContextProtocol.Elicitation.Property.Kind` (enum)
- `ModelContextProtocol.Elicitation.Required` (struct)
- `ModelContextProtocol.Elicitation.Schema` (struct)
- `ModelContextProtocol.Empty` (struct)
- `ModelContextProtocol.Failure` (struct)
- `ModelContextProtocol.Icon` (struct)
- `ModelContextProtocol.Icon.Theme` (enum)
- `ModelContextProtocol.Implementation` (struct)
- `ModelContextProtocol.Implementation.Version` (struct)
- `ModelContextProtocol.Initialize` (struct)
- `ModelContextProtocol.Initialize.Answer` (typealias)
- `ModelContextProtocol.Initialize.Result` (struct)
- `ModelContextProtocol.Initialized` (struct)
- `ModelContextProtocol.Input` (enum)
- `ModelContextProtocol.Input.Reply` (enum)
- `ModelContextProtocol.Input.Request` (enum)
- `ModelContextProtocol.Input.Required` (struct)
- `ModelContextProtocol.Input.Response` (enum)
- `ModelContextProtocol.Input.Retry` (struct)
- `ModelContextProtocol.Logging` (enum)
- `ModelContextProtocol.Logging.Level` (enum)
- `ModelContextProtocol.Logging.Message` (struct)
- `ModelContextProtocol.Logging.SetLevel` (struct)
- `ModelContextProtocol.Logging.SetLevel.Answer` (typealias)
- `ModelContextProtocol.Message` (protocol)
- `ModelContextProtocol.Meta` (struct)
- `ModelContextProtocol.Method` (struct)
- `ModelContextProtocol.Notification` (protocol)
- `ModelContextProtocol.Ping` (struct)
- `ModelContextProtocol.Ping.Answer` (typealias)
- `ModelContextProtocol.Progress` (struct)
- `ModelContextProtocol.Progress.Token` (enum)
- `ModelContextProtocol.Prompt` (struct)
- `ModelContextProtocol.Prompt.Argument` (struct)
- `ModelContextProtocol.Prompt.Get` (struct)
- `ModelContextProtocol.Prompt.Get.Answer` (typealias)
- `ModelContextProtocol.Prompt.Get.Result` (struct)
- `ModelContextProtocol.Prompt.List` (struct)
- `ModelContextProtocol.Prompt.List.Answer` (typealias)
- `ModelContextProtocol.Prompt.List.Result` (struct)
- `ModelContextProtocol.Prompt.ListChanged` (struct)
- `ModelContextProtocol.Prompt.Message` (struct)
- `ModelContextProtocol.Representable` (protocol)
- `ModelContextProtocol.Request` (protocol)
- `ModelContextProtocol.Resource` (struct)
- `ModelContextProtocol.Resource.Contents` (struct)
- `ModelContextProtocol.Resource.Contents.Body` (enum)
- `ModelContextProtocol.Resource.List` (struct)
- `ModelContextProtocol.Resource.List.Answer` (typealias)
- `ModelContextProtocol.Resource.List.Result` (struct)
- `ModelContextProtocol.Resource.ListChanged` (struct)
- `ModelContextProtocol.Resource.Read` (struct)
- `ModelContextProtocol.Resource.Read.Answer` (typealias)
- `ModelContextProtocol.Resource.Read.Result` (struct)
- `ModelContextProtocol.Resource.Subscribe` (struct)
- `ModelContextProtocol.Resource.Subscribe.Answer` (typealias)
- `ModelContextProtocol.Resource.Template` (struct)
- `ModelContextProtocol.Resource.Template.List` (struct)
- `ModelContextProtocol.Resource.Template.List.Answer` (typealias)
- `ModelContextProtocol.Resource.Template.List.Result` (struct)
- `ModelContextProtocol.Resource.Unsubscribe` (struct)
- `ModelContextProtocol.Resource.Unsubscribe.Answer` (typealias)
- `ModelContextProtocol.Resource.Updated` (struct)
- `ModelContextProtocol.Role` (enum)
- `ModelContextProtocol.Root` (struct)
- `ModelContextProtocol.Root.List` (struct)
- `ModelContextProtocol.Root.List.Answer` (typealias)
- `ModelContextProtocol.Root.List.Result` (struct)
- `ModelContextProtocol.Root.ListChanged` (struct)
- `ModelContextProtocol.Sampling` (enum)
- `ModelContextProtocol.Sampling.Block` (enum)
- `ModelContextProtocol.Sampling.Choice` (struct)
- `ModelContextProtocol.Sampling.Choice.Mode` (enum)
- `ModelContextProtocol.Sampling.Context` (enum)
- `ModelContextProtocol.Sampling.CreateMessage` (struct)
- `ModelContextProtocol.Sampling.CreateMessage.Answer` (typealias)
- `ModelContextProtocol.Sampling.CreateMessage.Result` (struct)
- `ModelContextProtocol.Sampling.Hint` (struct)
- `ModelContextProtocol.Sampling.Message` (struct)
- `ModelContextProtocol.Sampling.Message.Body` (enum)
- `ModelContextProtocol.Sampling.Outcome` (struct)
- `ModelContextProtocol.Sampling.Preferences` (struct)
- `ModelContextProtocol.Sampling.Use` (struct)
- `ModelContextProtocol.Subscription` (enum)
- `ModelContextProtocol.Subscription.Acknowledged` (struct)
- `ModelContextProtocol.Subscription.Filter` (struct)
- `ModelContextProtocol.Subscription.Listen` (struct)
- `ModelContextProtocol.Subscription.Listen.Answer` (typealias)
- `ModelContextProtocol.Task` (struct)
- `ModelContextProtocol.Task.Cancel` (struct)
- `ModelContextProtocol.Task.Cancel.Answer` (typealias)
- `ModelContextProtocol.Task.Changed` (struct)
- `ModelContextProtocol.Task.Created` (struct)
- `ModelContextProtocol.Task.Get` (struct)
- `ModelContextProtocol.Task.Get.Answer` (typealias)
- `ModelContextProtocol.Task.List` (struct)
- `ModelContextProtocol.Task.List.Answer` (typealias)
- `ModelContextProtocol.Task.List.Result` (struct)
- `ModelContextProtocol.Task.Metadata` (struct)
- `ModelContextProtocol.Task.Payload` (struct)
- `ModelContextProtocol.Task.Payload.Answer` (typealias)
- `ModelContextProtocol.Task.Status` (enum)
- `ModelContextProtocol.Tool` (struct)
- `ModelContextProtocol.Tool.Annotations` (struct)
- `ModelContextProtocol.Tool.Call` (struct)
- `ModelContextProtocol.Tool.Call.Answer` (typealias)
- `ModelContextProtocol.Tool.Call.Result` (struct)
- `ModelContextProtocol.Tool.Execution` (struct)
- `ModelContextProtocol.Tool.Execution.Support` (enum)
- `ModelContextProtocol.Tool.List` (struct)
- `ModelContextProtocol.Tool.List.Answer` (typealias)
- `ModelContextProtocol.Tool.List.Result` (struct)
- `ModelContextProtocol.Tool.ListChanged` (struct)
- `ModelContextProtocol.Version` (struct)
- `ModelContextProtocol.Version.Unsupported` (struct)

### Model_Context_Protocol_Client

- `ModelContextProtocol.Client` (struct)
- `ModelContextProtocol.Client.Agreement` (struct)
- `ModelContextProtocol.Client.Answers` (struct)
- `ModelContextProtocol.Client.Claim` (struct)
- `ModelContextProtocol.Client.Error` (enum)
- `ModelContextProtocol.Client.Limit` (enum)
- `ModelContextProtocol.Client.Notice` (enum)
- `ModelContextProtocol.Client.Options` (struct)
- `ModelContextProtocol.Client.Settings` (struct)
- `ModelContextProtocol.Client.Transport` (struct)

### Model_Context_Protocol_Client_Authorization

- `ModelContextProtocol.Client.Authorization` (class)

### Model_Context_Protocol_Interface

- `ModelContextProtocol.Server.Tool.Description` (struct)
- `ModelContextProtocol.Server.Tool.Members` (protocol)
- `ModelContextProtocol.Server.Tool.Operations` (protocol)

### Model_Context_Protocol_Server

- `ModelContextProtocol.Server` (struct)
- `ModelContextProtocol.Server.Completion` (struct)
- `ModelContextProtocol.Server.Completion.Complete` (typealias)
- `ModelContextProtocol.Server.Connection` (class)
- `ModelContextProtocol.Server.Context` (struct)
- `ModelContextProtocol.Server.Empty` (struct)
- `ModelContextProtocol.Server.Empty.Coder` (struct)
- `ModelContextProtocol.Server.Input` (protocol)
- `ModelContextProtocol.Server.Instance` (class)
- `ModelContextProtocol.Server.Parameter` (struct)
- `ModelContextProtocol.Server.Parameter.Mismatch` (struct)
- `ModelContextProtocol.Server.Prompt` (struct)
- `ModelContextProtocol.Server.Prompt.Get` (typealias)
- `ModelContextProtocol.Server.Resource` (struct)
- `ModelContextProtocol.Server.Resource.Template` (struct)
- `ModelContextProtocol.Server.Resource.Template.Read` (typealias)
- `ModelContextProtocol.Server.Schema` (enum)
- `ModelContextProtocol.Server.Seal` (struct)
- `ModelContextProtocol.Server.Tasks` (struct)
- `ModelContextProtocol.Server.Tool` (struct)
- `ModelContextProtocol.Server.Tool.Answer` (typealias)
- `ModelContextProtocol.Server.Tool.Environment` (enum)
- `ModelContextProtocol.Server.Tool.Outcome` (enum)

### Model_Context_Protocol_Server_HTTP

- `ModelContextProtocol.Server.Gate` (struct)
- `ModelContextProtocol.Server.HTTP` (struct)
- `ModelContextProtocol.Server.HTTP.Sessions` (class)
- `ModelContextProtocol.Server.HTTP.Sessions.Owner` (typealias)
