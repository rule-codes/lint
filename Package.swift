// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "lint",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Lint", targets: ["Lint"])
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/source",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/text",
            branch: "main",
            traits: ["Byte"]
        ),
        .package(
            url: "https://github.com/rule-codes/byte",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/diagnostic",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/cardinal",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/tagged",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ownership",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/standard-library-extensions",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/glob", branch: "main", traits: ["Parser"]),
        .package(url: "https://github.com/rule-codes/manifest", branch: "main", traits: ["Parser"]),
        .package(url: "https://github.com/rule-codes/git", branch: "main"),
        .package(url: "https://github.com/rule-codes/package", branch: "main"),
        .package(url: "https://github.com/rule-codes/version", branch: "main", traits: ["Parser"]),
        .package(url: "https://github.com/rule-codes/uri", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main", traits: ["Glob"]),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/kernel", branch: "main"),
        .package(url: "https://github.com/rule-codes/manifest-loader", branch: "main"),
        .package(url: "https://github.com/rule-codes/manifest-resolver", branch: "main"),
        .package(url: "https://github.com/rule-codes/manifest-executable", branch: "main"),
        .package(url: "https://github.com/rule-codes/package-manager", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
    ],
    targets: [
        .target(
            name: "Lint",
            dependencies: [
                .product(name: "Source", package: "source"),
                .product(name: "Text", package: "text"),
                .product(name: "Diagnostic", package: "diagnostic"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Ownership", package: "ownership"),
                .product(
                    name: "Standard Library Extensions",
                    package: "standard-library-extensions"
                ),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Glob", package: "glob"),
                .product(name: "Git", package: "git"),
                .product(name: "Manifest", package: "manifest"),
                .product(name: "Package", package: "package"),
                .product(name: "Environment", package: "environment"),
                .product(name: "File System", package: "file-system"),
                .product(name: "JSON", package: "json"),
                .product(name: "Manifest Executable", package: "manifest-executable"),
                .product(name: "Manifest Loader", package: "manifest-loader"),
                .product(name: "Manifest Resolver", package: "manifest-resolver"),
                .product(name: "Package Manager Model", package: "package-manager"),
                .product(name: "Process", package: "process"),
                .product(name: "URI", package: "uri"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "Version", package: "version"),
            ]
        ),
        .testTarget(
            name: "Lint Tests",
            dependencies: [
                .target(name: "Lint"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Text", package: "text"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Environment", package: "environment"),
                .product(name: "File System", package: "file-system"),
                .product(name: "JSON", package: "json"),
                .product(name: "Kernel", package: "kernel"),
                .product(name: "Manifest Executable", package: "manifest-executable"),
                .product(name: "Package", package: "package"),
                .product(name: "Package Manager Model", package: "package-manager"),
                .product(name: "Path", package: "path"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ],
            path: "Tests/Lint Tests"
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
