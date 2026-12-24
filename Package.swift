// swift-tools-version: 6.4
import PackageDescription

let posix: [Platform] = [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux]

let package = Package(
    name: "model-context-protocol",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "Model Context Protocol",
            targets: ["Model Context Protocol"]
        ),
        .library(
            name: "Model Context Protocol Server",
            targets: ["Model Context Protocol Server"]
        ),
        .library(
            name: "Model Context Protocol Server HTTP",
            targets: ["Model Context Protocol Server HTTP"]
        ),
        .library(
            name: "Model Context Protocol Client",
            targets: ["Model Context Protocol Client"]
        ),
        .library(
            name: "Model Context Protocol Client HTTP",
            targets: ["Model Context Protocol Client HTTP"]
        ),
        .library(
            name: "Model Context Protocol Client Process",
            targets: ["Model Context Protocol Client Process"]
        ),
        .library(
            name: "Model Context Protocol Client Authorization",
            targets: ["Model Context Protocol Client Authorization"]
        ),
        .library(
            name: "Model Context Protocol Interface",
            targets: ["Model Context Protocol Interface"]
        ),
    ],
    traits: [
        .trait(
            name: "HTTP",
            description: "Model Context Protocol Server HTTP: the server over Streamable HTTP, with RFC 9110 requests and responses."
        ),
        .trait(
            name: "ClientHTTP",
            description: "Model Context Protocol Client HTTP: the client over Streamable HTTP, over any client of http-client"
        ),
        .trait(
            name: "ClientProcess",
            description: "Model Context Protocol Client Process: the client over the standard streams of a program it starts, over process"
        ),
        .trait(
            name: "ClientAuthorization",
            description: "Model Context Protocol Client Authorization: a token for a server that asks for one, over oauth"
        ),
        .trait(
            name: "Interface",
            description: "Model Context Protocol Interface: the tools of a server from an interface of interface and an implementation of it"
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/json-rpc",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/clock", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/http", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4648", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6749", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9728", branch: "main"),
        .package(url: "https://github.com/rule-codes/kernel", branch: "main"),
        .package(url: "https://github.com/rule-codes/domain-name-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-1035", branch: "main"),
        .package(url: "https://github.com/rule-codes/ip-address", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/stream", branch: "main"),
        .package(url: "https://github.com/rule-codes/whatwg-html", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/http-client",
            branch: "main",
            traits: [.defaults, .trait(name: "Public", condition: .when(traits: ["ClientAuthorization"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/oauth",
            branch: "main",
            traits: [.defaults, .trait(name: "Discovery", condition: .when(traits: ["ClientAuthorization"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/process",
            branch: "main",
            traits: [.defaults, .trait(name: "IO", condition: .when(traits: ["ClientProcess"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/thread",
            branch: "main",
            traits: [.defaults, .trait(name: "Event", condition: .when(traits: ["ClientProcess"]))]
        ),
        .package(url: "https://github.com/rule-codes/json", branch: "main", traits: ["Macros", "Operation"]),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6750", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6454", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/operation", branch: "main"),
    ],
    targets: [
        .target(
            name: "Model Context Protocol",
            dependencies: [
                .product(name: "JSON RPC", package: "json-rpc"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ]
        ),
        .target(
            name: "Model Context Protocol Server",
            dependencies: [
                .target(name: "Model Context Protocol"),
                .product(name: "JSON", package: "json"),
                .product(name: "JSON RPC", package: "json-rpc"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ]
        ),
        .target(
            name: "Model Context Protocol Server HTTP",
            dependencies: [
                .target(name: "Model Context Protocol Server"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["HTTP"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["HTTP"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["HTTP"])),
                .product(name: "IETF RFC 6454", package: "ietf-rfc-6454", condition: .when(traits: ["HTTP"])),
            ]
        ),
        .target(
            name: "Model Context Protocol Client",
            dependencies: [
                .target(name: "Model Context Protocol"),
                .product(name: "Either", package: "either"),
                .product(name: "JSON RPC", package: "json-rpc"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ]
        ),
        .target(
            name: "Model Context Protocol Client HTTP",
            dependencies: [
                .target(name: "Model Context Protocol Client"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "JSON RPC", package: "json-rpc", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "WHATWG HTML", package: "whatwg-html", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "WHATWG HTML Server Sent Events", package: "whatwg-html", condition: .when(traits: ["ClientHTTP"])),
            ]
        ),
        .target(
            name: "Model Context Protocol Client Process",
            dependencies: [
                .target(name: "Model Context Protocol Client"),
                .product(name: "Byte", package: "byte", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "JSON", package: "json", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "Kernel", package: "kernel", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "Kernel Event", package: "kernel", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "Process", package: "process", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "Stream", package: "stream", condition: .when(platforms: posix, traits: ["ClientProcess"])),
                .product(name: "Thread Event Stream", package: "thread", condition: .when(platforms: posix, traits: ["ClientProcess"])),
            ]
        ),
        .target(
            name: "Model Context Protocol Client Authorization",
            dependencies: [
                .target(name: "Model Context Protocol Client"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 6749", package: "ietf-rfc-6749", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 9728", package: "ietf-rfc-9728", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "OAuth", package: "oauth", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "OAuth Discovery", package: "oauth", condition: .when(traits: ["ClientAuthorization"])),
            ]
        ),
        .target(
            name: "Model Context Protocol Interface",
            dependencies: [
                .target(name: "Model Context Protocol Server"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "JSON Operation", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Interface"])),
                .product(name: "Operation", package: "operation", condition: .when(traits: ["Interface"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259", condition: .when(traits: ["Interface"])),
            ]
        ),
        .testTarget(
            name: "Model Context Protocol Tests",
            dependencies: [
                .target(name: "Model Context Protocol"),
                .product(name: "JSON", package: "json"),
                .product(name: "JSON RPC", package: "json-rpc"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ],
            exclude: ["Fixtures"]
        ),
        .testTarget(
            name: "Model Context Protocol Server Tests",
            dependencies: [
                .target(name: "Model Context Protocol Server"),
                .product(name: "JSON", package: "json"),
            ]
        ),
        .testTarget(
            name: "Model Context Protocol Client Tests",
            dependencies: [
                .target(name: "Model Context Protocol Client"),
                .target(name: "Model Context Protocol Server"),
                .product(name: "Clock Concurrency", package: "clock"),
                .product(name: "Either", package: "either"),
                .product(name: "JSON", package: "json"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ]
        ),
        .testTarget(
            name: "Model Context Protocol Client HTTP Tests",
            dependencies: [
                .target(name: "Model Context Protocol Client"),
                .target(name: "Model Context Protocol Client HTTP"),
                .target(name: "Model Context Protocol Server"),
                .target(name: "Model Context Protocol Server HTTP"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "Either", package: "either", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["ClientHTTP"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["ClientHTTP"])),
            ]
        ),
        .testTarget(
            name: "Model Context Protocol Client Process Tests",
            dependencies: [
                .target(name: "Model Context Protocol Client"),
                .target(name: "Model Context Protocol Client Process"),
                .product(name: "Either", package: "either", condition: .when(traits: ["ClientProcess"])),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259", condition: .when(traits: ["ClientProcess"])),
                .product(name: "Process", package: "process", condition: .when(traits: ["ClientProcess"])),
            ]
        ),
        .testTarget(
            name: "Model Context Protocol Client Authorization Tests",
            dependencies: [
                .target(name: "Model Context Protocol Client"),
                .target(name: "Model Context Protocol Client HTTP"),
                .target(name: "Model Context Protocol Client Authorization"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "Domain Name System", package: "domain-name-system", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "Either", package: "either", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "HTTP Client Public", package: "http-client", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 1035", package: "ietf-rfc-1035", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 6749", package: "ietf-rfc-6749", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "IP Address", package: "ip-address", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "OAuth", package: "oauth", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "OAuth Discovery", package: "oauth", condition: .when(traits: ["ClientAuthorization"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["ClientAuthorization"])),
            ]
        ),
        .testTarget(
            name: "Model Context Protocol Interface Tests",
            dependencies: [
                .target(name: "Model Context Protocol Server"),
                .target(name: "Model Context Protocol Interface"),
                .product(name: "JSON", package: "json"),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Interface"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Interface"])),
            ]
        ),
        .testTarget(
            name: "Model Context Protocol Server HTTP Tests",
            dependencies: [
                .target(name: "Model Context Protocol Server"),
                .target(name: "Model Context Protocol Server HTTP"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["HTTP"])),
                .product(name: "JSON", package: "json"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["HTTP"])),
                .product(name: "IETF RFC 6454", package: "ietf-rfc-6454", condition: .when(traits: ["HTTP"])),
                .product(name: "IETF RFC 6750", package: "ietf-rfc-6750", condition: .when(traits: ["HTTP"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["HTTP"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
