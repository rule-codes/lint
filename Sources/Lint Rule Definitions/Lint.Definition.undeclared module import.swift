public import Lint_Place

extension Lint.Definition {
    public static var `undeclared module import`: Self {
        let manifest = """
            let package = Package(
                name: "swift-kernel",
                products: [.library(name: "Kernel File", targets: ["Kernel File"])],
                targets: [
                    .target(name: "Kernel Core"),
                    .target(
                        name: "Kernel File",
                        dependencies: [
                            "Kernel Core",
                            .product(name: "Darwin Kernel", package: "swift-darwin"),
                        ]
                    ),
                    .testTarget(name: "Kernel File Tests", dependencies: ["Kernel File"]),
                ]
            )
            """
        return Lint.Definition(
            Rule::Rule(
                "undeclared module import",
                statement: "A module that a file imports is a target of its package or a product its manifest names.",
                reason: "An import of any other module builds only because another dependency pulls the module in.",
                basis: .judgement("PACKAGE-DEPENDENCY-DECLARED"),
                fix: nil,
                cases: [
                    .init(
                        "undeclared",
                        "`‹path›:‹line›` imports `‹module›`, which is neither a target of this package nor a product its manifest names. "
                            + "It builds only because another dependency pulls the module in. Name the product that provides it, or reach it "
                            + "through the package that re-exports it. The rule reads the manifest's spelling: it checks multi-word modules "
                            + "(`A_B`) against product and target names, and does not check single-word modules."
                    )
                ],
                check: .detector(
                    sees: "the imports under `Sources` and `Tests` against the names in the package manifest; single-word modules, "
                        + "the toolchain's own `wasi_pthread`, fixtures, `Tests/Allocations` and nested packages are passed over",
                    repair: .cheap
                )
            ),
            applies: .holds(
                Guidance.Fact(
                    "in a file named as a package manifest",
                    test: Predicate { place in
                        let name = place.path.portable.split(separator: "/").last ?? ""
                        return name == "Package.swift" || (name.hasPrefix("Package@swift-") && name.hasSuffix(".swift"))
                    }
                )
            ),
            examples: [
                .breach(
                    "transitive standard",
                    at: Lint.Place(
                        "Package.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Sources/Kernel File/Kernel.File.Move.swift": "#if os(macOS)\ninternal import "
                                + "Darwin_Kernel_Standard\n#endif"
                        ])
                    ),
                    manifest
                ),
                .passes(
                    "declared product and own target",
                    at: Lint.Place(
                        "Package.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Sources/Kernel File/Kernel.File.Move.swift": "public import Darwin_Kernel\nimport Kernel_Core",
                            "Tests/Kernel File Tests/Move Tests.swift": "import Kernel_File\nimport Testing",
                        ])
                    ),
                    manifest
                ),
                .passes(
                    "system and single word modules",
                    at: Lint.Place(
                        "Package.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Sources/Kernel File/Kernel.File.Move.swift": "import Darwin\nimport _Concurrency\nimport Synchronization\nimport wasi_pthread"
                        ])
                    ),
                    manifest
                ),
                .passes(
                    "nested package",
                    at: Lint.Place(
                        "Package.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Tests/Package.swift": "import PackageDescription",
                            "Tests/Sources/Probe/Probe.swift": "import Other_Module",
                        ])
                    ),
                    manifest
                ),
                .passes(
                    "test fixture",
                    at: Lint.Place(
                        "Package.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Tests/Kernel File Tests/Fixtures/sample/Sources/Probe.swift": "import Other_Module"
                        ])
                    ),
                    manifest
                ),
                .passes(
                    "counted calls outside the manifest",
                    at: Lint.Place(
                        "Package.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Tests/Allocations/Kernel File/Move Counts Tests.swift": "import Linux_Kernel_Memory_Standard"
                        ])
                    ),
                    manifest
                ),
                .breach(
                    "test target",
                    at: Lint.Place(
                        "Package.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Tests/Kernel File Tests/Move Tests.swift": "import POSIX_Kernel_File"
                        ])
                    ),
                    manifest
                ),
                .outside("outside manifest", at: "Sources/Kernel File/Kernel.File.Move.swift", "internal import Darwin_Kernel_Standard"),
            ]
        )
    }
}
