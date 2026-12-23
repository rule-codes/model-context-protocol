// swift-tools-version: 6.4
import PackageDescription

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
