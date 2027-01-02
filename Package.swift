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
        .library(name: "Lint", targets: ["Lint"]),
        .library(name: "Lint Place", targets: ["Lint Place"]),
        .library(name: "Lint Rule Definitions", targets: ["Lint Rule Definitions"]),
        .library(name: "Lint Reporter", targets: ["Lint Reporter"]),

        .library(
            name: "Lint Rule Structure",
            targets: ["Lint Rule Structure"]
        ),

        .library(
            name: "Lint Rule Closure",
            targets: ["Lint Rule Closure"]
        ),

        .library(
            name: "Lint Rule Try",
            targets: ["Lint Rule Try"]
        ),

        .library(
            name: "Lint Rule Memory",
            targets: ["Lint Rule Memory"]
        ),

        .library(
            name: "Lint Rule Testing",
            targets: ["Lint Rule Testing"]
        ),

        .library(
            name: "Lint Rule Idiom",
            targets: ["Lint Rule Idiom"]
        ),

        .library(
            name: "Lint Rule Suppression",
            targets: ["Lint Rule Suppression"]
        ),

        .library(
            name: "Lint Rule Platform",
            targets: ["Lint Rule Platform"]
        ),

        .library(
            name: "Lint Rule Throws",
            targets: ["Lint Rule Throws"]
        ),

        .library(
            name: "Lint Rule Concurrency",
            targets: ["Lint Rule Concurrency"]
        ),

        .library(
            name: "Lint Rule Scope",
            targets: ["Lint Rule Scope"]
        ),

        .library(
            name: "Lint Rule Package",
            targets: ["Lint Rule Package"]
        ),

        .library(
            name: "Lint Rule Test Support",
            targets: ["Lint Rule Test Support"]
        ),

        .library(
            name: "Lint Rule",
            targets: ["Lint Rule"]
        ),

        .library(name: "Lint Engine", targets: ["Lint Engine"]),
        .library(name: "Lint Check", targets: ["Lint Check"]),
        .library(name: "Lint Check Swift Format", targets: ["Lint Check Swift Format"]),
        .library(name: "Lint Check SwiftLint", targets: ["Lint Check SwiftLint"]),
        .library(name: "Lint Check Runner", targets: ["Lint Check Runner"]),
        .library(name: "Lint Check Execution", targets: ["Lint Check Execution"]),
        .library(name: "Lint Check Report", targets: ["Lint Check Report"]),
        .library(name: "Lint Check Repair", targets: ["Lint Check Repair"]),
        .executable(name: "swift-linter", targets: ["Lint CLI"]),
    ],
    traits: [
        .trait(name: "Rule", description: "The ready-made lint rules, and what a package of rules is tested with"),
        .trait(name: "Reporter", description: "The text, SARIF and structured reports of a run's findings"),
        .trait(name: "Runner", description: "The runner that a Lint.swift or a runner package runs"),
        .trait(name: "Command", description: "The swift-linter command, over the runner", enabledTraits: ["Runner"]),
        .trait(
            name: "Check",
            description: "One check of a subject by several engines (swift-format, SwiftLint, the runner): its measurements, report and repair",
            enabledTraits: ["Runner"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/guidance", branch: "main"),
        .package(url: "https://github.com/rule-codes/rule", branch: "main"),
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
        .package(url: "https://github.com/rule-codes/git", branch: "main", traits: [.trait(name: "JSON", condition: .when(traits: ["Check"]))]),
        .package(url: "https://github.com/rule-codes/package", branch: "main"),
        .package(url: "https://github.com/rule-codes/version", branch: "main", traits: ["Parser"]),
        .package(url: "https://github.com/rule-codes/uri", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/environment", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main", traits: ["Glob"]),
        .package(
            url: "https://github.com/rule-codes/json",
            branch: "main",
            traits: [
                .trait(name: "Macros", condition: .when(traits: ["Check"])),
                .trait(name: "Version", condition: .when(traits: ["Check"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/kernel", branch: "main"),
        .package(url: "https://github.com/rule-codes/manifest-loader", branch: "main"),
        .package(url: "https://github.com/rule-codes/manifest-resolver", branch: "main"),
        .package(url: "https://github.com/rule-codes/manifest-executable", branch: "main"),
        .package(url: "https://github.com/rule-codes/package-manager", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/terminal", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9945", branch: "main", traits: ["Terminal"]),
        .package(
            url: "https://github.com/rule-codes/microsoft-windows-32",
            branch: "main",
            traits: ["Terminal", .trait(name: "Directory", condition: .when(traits: ["Command"]))]
        ),
        .package(url: "https://github.com/rule-codes/command", branch: "main"),
        .package(url: "https://github.com/rule-codes/nist-fips-180", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro", "Syntax"]),
        .package(url: "https://github.com/rule-codes/algebra", branch: "main", traits: [.defaults, "Syntax"]),
    ],
    targets: [
        .target(
            name: "Lint Place",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Guidance", package: "guidance"),
                .product(name: "Path", package: "path"),
                .product(name: "Product Macro", package: "product"),
                .product(name: "Rule", package: "rule"),
            ]
        ),
        .target(
            name: "Lint Rule Definitions",
            dependencies: [
                .target(name: "Lint Place")
            ]
        ),
        .target(
            name: "Lint",
            dependencies: [
                .target(name: "Lint Place"),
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
                .product(name: "Path", package: "path"),
            ]
        ),
        .target(
            name: "Lint Reporter",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Reporter", "Runner"])),
                .product(name: "Environment", package: "environment", condition: .when(traits: ["Reporter", "Runner"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Reporter", "Runner"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Reporter", "Runner"])),
                .product(name: "Terminal", package: "terminal", condition: .when(traits: ["Reporter", "Runner"])),
                .product(
                    name: "ISO 9945 Kernel Terminal",
                    package: "iso-9945",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux], traits: ["Reporter", "Runner"])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Terminal",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows], traits: ["Reporter", "Runner"])
                ),
            ]
        ),
        .testTarget(
            name: "Lint Place Tests",
            dependencies: [
                .target(name: "Lint Place")
            ]
        ),
        .testTarget(
            name: "Lint Reporter Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Reporter"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Environment", package: "environment"),
                .product(name: "File System", package: "file-system"),
                .product(name: "JSON", package: "json"),
                .product(name: "Kernel", package: "kernel"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
                .product(name: "Terminal", package: "terminal", condition: .when(traits: ["Reporter", "Runner"])),
            ]
        ),
        .testTarget(
            name: "Lint Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Text", package: "text"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Environment", package: "environment"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Glob", package: "glob"),
                .product(name: "JSON", package: "json"),
                .product(name: "Kernel", package: "kernel"),
                .product(name: "Manifest Executable", package: "manifest-executable"),
                .product(name: "Package", package: "package"),
                .product(name: "Package Manager Model", package: "package-manager"),
                .product(name: "URI", package: "uri"),
                .product(name: "Path", package: "path"),
                .product(name: "Process", package: "process"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ],
            path: "Tests/Lint Tests"
        ),

        .target(
            name: "Lint Engine",
            dependencies: [
                .target(name: "Lint"),
                .target(name: "Lint Place"),
                .target(name: "Lint Reporter"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Runner"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Runner"])),
                .product(name: "Git", package: "git"),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Runner"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Runner"])),
                .product(name: "Process", package: "process", condition: .when(traits: ["Runner"])),
                .product(name: "Process Current", package: "process", condition: .when(traits: ["Runner"])),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Runner"])),
                .product(name: "Terminal", package: "terminal", condition: .when(traits: ["Runner"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Runner"])),
                .product(name: "Version", package: "version", condition: .when(traits: ["Runner"])),
            ]
        ),
        .executableTarget(
            name: "lint-engine-report-fixture",
            dependencies: [
                .target(name: "Lint Engine")
            ],
            path: "Tests/Fixtures/report-format-executable"
        ),
        .executableTarget(
            name: "lint-engine-invalid-control-fixture",
            dependencies: [
                .target(name: "Lint Engine")
            ],
            path: "Tests/Fixtures/report-format-invalid-executable"
        ),
        .executableTarget(
            name: "lint-engine-dependencies-fixture",
            dependencies: [
                .target(name: "Lint Engine")
            ],
            path: "Tests/Fixtures/dependencies-executable"
        ),
        .executableTarget(
            name: "lint-engine-bundle-fixture",
            dependencies: [
                .target(name: "Lint Engine")
            ],
            path: "Tests/Fixtures/bundle-channel-executable"
        ),
        .executableTarget(
            name: "lint-engine-bundle-empty-fixture",
            dependencies: [
                .target(name: "Lint Engine")
            ],
            path: "Tests/Fixtures/bundle-channel-empty-executable"
        ),
        .testTarget(
            name: "Lint Engine Tests",
            dependencies: [
                .target(name: "Lint Engine"),
                .target(name: "Lint"),
                .target(name: "Lint Place"),
                .target(name: "Lint Reporter"),
                .product(name: "Environment", package: "environment", condition: .when(traits: ["Runner"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Runner"])),
                .product(name: "Process", package: "process", condition: .when(traits: ["Runner"])),
            ]
        ),

        .target(
            name: "Lint Check",
            dependencies: [
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint"),
                .target(name: "Lint Place"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Check"])),
                .product(name: "Diagnostic", package: "diagnostic", condition: .when(traits: ["Check"])),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "Git JSON", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "JSON Version", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "NIST FIPS 180", package: "nist-fips-180", condition: .when(traits: ["Check"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Check"])),
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["Check"])),
                .product(name: "Source", package: "source", condition: .when(traits: ["Check"])),
                .product(name: "Version", package: "version", condition: .when(traits: ["Check"])),
            ]
        ),
        .target(
            name: "Lint Check Swift Format",
            dependencies: [
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint Check"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Check"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Check"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Check"])),
            ]
        ),
        .target(
            name: "Lint Check SwiftLint",
            dependencies: [
                .target(name: "Lint Check"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Check"])),
            ]
        ),
        .target(
            name: "Lint Check Runner",
            dependencies: [
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint"),
                .target(name: "Lint Check"),
                .target(name: "Lint Engine"),
                .target(name: "Lint Place"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Check"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Check"])),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Check"])),
            ]
        ),
        .target(
            name: "Lint Check Execution",
            dependencies: [
                .target(name: "Lint Check"),
                .target(name: "Lint Check Runner"),
                .target(name: "Lint Check Swift Format"),
                .target(name: "Lint Check SwiftLint"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
            ]
        ),
        .target(
            name: "Lint Check Report",
            dependencies: [
                .target(name: "Lint Check"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "Git JSON", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "JSON Macros", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "Version", package: "version", condition: .when(traits: ["Check"])),
            ]
        ),
        .target(
            name: "Lint Check Repair",
            dependencies: [
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint Check"),
                .target(name: "Lint Check Report"),
                .target(name: "Lint Place"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "NIST FIPS 180", package: "nist-fips-180", condition: .when(traits: ["Check"])),
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["Check"])),
            ]
        ),
        .testTarget(
            name: "Lint Check Tests",
            dependencies: [
                .target(name: "Lint Check"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Check"])),
                .product(name: "Version", package: "version", condition: .when(traits: ["Check"])),
            ]
        ),
        .testTarget(
            name: "Lint Check Swift Format Tests",
            dependencies: [
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint Check"),
                .target(name: "Lint Check Swift Format"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Check"])),
            ]
        ),
        .testTarget(
            name: "Lint Check SwiftLint Tests",
            dependencies: [
                .target(name: "Lint Check"),
                .target(name: "Lint Check SwiftLint"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
            ]
        ),
        .testTarget(
            name: "Lint Check Runner Tests",
            dependencies: [
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint"),
                .target(name: "Lint Check"),
                .target(name: "Lint Check Runner"),
                .target(name: "Lint Place"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Check"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Check"])),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Check"])),
            ]
        ),
        .testTarget(
            name: "Lint Check Execution Tests",
            dependencies: [
                .target(name: "Lint Check Report"),
                .target(name: "Lint Check Swift Format"),
                .target(name: "Lint Check SwiftLint"),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Check"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint Check"),
                .target(name: "Lint Check Execution"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Check"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Check"])),
                .product(name: "Version", package: "version", condition: .when(traits: ["Check"])),
            ]
        ),
        .testTarget(
            name: "Lint Check Report Tests",
            dependencies: [
                .target(name: "Lint Check"),
                .target(name: "Lint Check Report"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "Version", package: "version", condition: .when(traits: ["Check"])),
            ]
        ),
        .testTarget(
            name: "Lint Check Repair Tests",
            dependencies: [
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Check"])),
                .target(name: "Lint Check"),
                .target(name: "Lint Check Repair"),
                .product(name: "Git", package: "git", condition: .when(traits: ["Check"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Check"])),
                .product(name: "NIST FIPS 180", package: "nist-fips-180", condition: .when(traits: ["Check"])),
            ]
        ),
        .executableTarget(
            name: "Lint CLI",
            dependencies: [
                .target(name: "Lint Engine"),
                .target(name: "Lint Place"),
                .target(name: "Lint Reporter"),
                .product(name: "Command", package: "command", condition: .when(traits: ["Command"])),
                .product(name: "Environment", package: "environment", condition: .when(traits: ["Command"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Command"])),
                .product(name: "Kernel", package: "kernel", condition: .when(traits: ["Command"])),
                .product(name: "Terminal", package: "terminal", condition: .when(traits: ["Command"])),
                .product(
                    name: "Microsoft Windows 32 Kernel Directory",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows], traits: ["Command"])
                ),
                .product(
                    name: "Microsoft Windows 32 Kernel Terminal",
                    package: "microsoft-windows-32",
                    condition: .when(platforms: [.windows], traits: ["Command"])
                ),
            ]
        ),
        .executableTarget(
            name: "lint-cli-exit-fixture",
            dependencies: [
                .product(name: "Process", package: "process", condition: .when(traits: ["Command"])),
                .product(name: "Process Current", package: "process", condition: .when(traits: ["Command"])),
            ],
            path: "Tests/Fixtures/exit-status-executable"
        ),
        .testTarget(
            name: "Lint CLI Tests",
            dependencies: [
                .target(name: "Lint CLI"),
                .target(name: "lint-cli-exit-fixture"),
                .target(name: "lint-engine-report-fixture"),
                .target(name: "Lint Engine"),
                .target(name: "Lint Place"),
                .target(name: "Lint Reporter"),
                .product(name: "Environment", package: "environment", condition: .when(traits: ["Command"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Command"])),
                .product(name: "File System Test Support", package: "file-system", condition: .when(traits: ["Command"])),
                .product(name: "JSON", package: "json", condition: .when(traits: ["Command"])),
                .product(name: "Process", package: "process", condition: .when(traits: ["Command"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Command"])),
            ]
        ),

        .target(
            name: "Lint Rule Structure",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Closure",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .target(name: "Lint Rule Scope"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Try",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .target(name: "Lint Rule Scope"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Memory",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .target(name: "Lint Rule Scope"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Testing",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Idiom",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Rule Scope"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Rule"])),
                .product(name: "Algebra Shape Syntax", package: "algebra", condition: .when(traits: ["Rule"])),
                .product(name: "Product Syntax", package: "product", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Platform",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Throws",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Rule Scope"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Concurrency",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .target(name: "Lint Rule Scope"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Suppression",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Package",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Definitions"),
                .target(name: "Lint Rule Scope"),
                .product(name: "Package", package: "package", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Scope",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Rule"])),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Idiom"),
                .target(name: "Lint Rule Memory"),
                .target(name: "Lint Rule Package"),
                .target(name: "Lint Rule Platform"),
                .target(name: "Lint Rule Structure"),
                .target(name: "Lint Rule Suppression"),
                .target(name: "Lint Rule Testing"),
                .target(name: "Lint Rule Throws"),
                .target(name: "Lint Rule Concurrency"),
                .product(name: "Path", package: "path", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .target(
            name: "Lint Rule Test Support",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint Rule"),
                .product(name: "File System Test Support", package: "file-system", condition: .when(traits: ["Rule"])),
            ],
            path: "Tests/Support"
        ),

        .testTarget(
            name: "Lint Rule Structure Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Rule Structure"),
                .target(name: "Lint Rule Test Support"),
                .target(name: "Lint"),
            ]
        ),
        .testTarget(
            name: "Lint Rule Closure Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Closure"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Engine"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Try Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Try"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Engine"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Rule"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Memory Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .target(name: "Lint Rule Memory"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Engine"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Rule"])),
            ]
        ),
        .testTarget(
            name: "Lint Rule Testing Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .target(name: "Lint Rule Testing"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Idiom Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .target(name: "Lint Rule Idiom"),
                .target(name: "Lint Rule Definitions"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Engine"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Package Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule Package"),
                .target(name: "Lint Rule Scope"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Platform Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .target(name: "Lint Rule Platform"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Concurrency Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .target(name: "Lint Rule Concurrency"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Engine"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Throws Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .target(name: "Lint Rule Throws"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint Engine"),
                .product(name: "Text", package: "text", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Definitions Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint"),
                .target(name: "Lint Rule"),
                .target(name: "Lint Rule Definitions"),
                .target(name: "Lint Rule Concurrency"),
                .target(name: "Lint Rule Idiom"),
                .target(name: "Lint Rule Memory"),
                .target(name: "Lint Rule Package"),
                .target(name: "Lint Rule Platform"),
                .target(name: "Lint Rule Structure"),
                .target(name: "Lint Rule Suppression"),
                .target(name: "Lint Rule Testing"),
                .target(name: "Lint Rule Throws"),
            ]
        ),

        .testTarget(
            name: "Lint Rule Scope Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .target(name: "Lint Rule Scope"),
                .target(name: "Lint Rule Test Support"),
                .target(name: "Lint"),
                .product(name: "File System", package: "file-system", condition: .when(traits: ["Rule"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
            ]
        ),

        .testTarget(
            name: "Lint Rule Suppression Tests",
            dependencies: [
                .target(name: "Lint Place"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Rule"])),
                .target(name: "Lint"),
                .target(name: "Lint Rule Suppression"),
                .target(name: "Lint Rule Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Rule"])),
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
