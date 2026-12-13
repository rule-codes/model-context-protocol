// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "linux-foundation-model-context-protocol",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "Linux Foundation Model Context Protocol",
            targets: ["Linux Foundation Model Context Protocol"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/linux-foundation", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/json-rpc",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
    ],
    targets: [
        .target(
            name: "Linux Foundation Model Context Protocol",
            dependencies: [
                .product(name: "Linux Foundation", package: "linux-foundation"),
                .product(name: "JSON RPC", package: "json-rpc"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ]
        ),
        .testTarget(
            name: "Linux Foundation Model Context Protocol Tests",
            dependencies: [
                .target(name: "Linux Foundation Model Context Protocol"),
                .product(name: "JSON RPC", package: "json-rpc"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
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
