import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftParser
    import Testing

    @testable import Lint_Rule_Package

    @Suite struct `Lint.Rule.Package.Manifest Tests` {

        private static func manifest(_ arguments: Swift::String) -> Lint.Rule.Package.Manifest {
            Lint.Rule.Package.Manifest(Parser.parse(source: "let package = Package(\(arguments))"))
        }

        @Test
        func `a trait enables what it implies, and the defaults hold when no one asks`() {
            let manifest = Self.manifest(
                #"traits: [.default(enabledTraits: ["A"]), .trait(name: "A", enabledTraits: ["B"]), .trait(name: "C")]"#
            )
            #expect(manifest.enabled([]) == ["A", "B"])
            var request = Lint.Rule.Package.Manifest.Request()
            request.traits = ["C", "Unknown"]
            #expect(manifest.enabled([request]) == ["C", "Unknown"])
        }

        @Test
        func `a package loads what its products reach under the enabled traits`() {
            let manifest = Self.manifest(
                #"""
                products: [.library(name: "A", targets: ["A", "Absent"])],
                targets: [
                    .target(name: "A", dependencies: [
                        .target(name: "B", condition: .when(traits: ["Extra"])),
                        .byName(name: "C"),
                    ]),
                    .target(name: "B", dependencies: [.product(name: "One", package: "one")]),
                    .target(name: "C", dependencies: [.product(name: "Two", package: "two"), "D"]),
                    .target(name: "D"),
                ]
                """#
            )
            #expect(manifest.loads("two", enabled: []) == true)
            #expect(manifest.loads("one", enabled: []) == false)
            #expect(manifest.loads("one", enabled: ["Extra"]) == true)
            #expect(manifest.targets["D"]?.isEmpty == true)
        }

        @Test
        func `a manifest that computes its lists is not understood`() {
            let manifest = Self.manifest("products: products, targets: targets")
            #expect(manifest.products.isEmpty)
            #expect(manifest.loads("one", enabled: []) == nil)
        }

        @Test
        func `the identity of a location is its last path component`() {
            #expect(Lint.Rule.Package.identity(location: "git@github.com:Example/Rules.git") == "rules")
            #expect(Lint.Rule.Package.identity(location: "/").isEmpty)
        }

        @Test(arguments: [
            ("Package@swift-6.3.swift", "", true),
            ("Package@swift-6.3.txt", "", false),
            ("Example/Package.swift", "import PackageDescription", true),
            ("Example/Package.swift", "let package = Package(name: \"example\")", true),
            ("Example/Package.swift", "let package = other()\nstruct Package {}", false),
            ("Sources/Package.swift", "import PackageDescription", false),
        ])
        func `a file is a manifest by its name, and in a folder by what it says`(
            path: Swift::String,
            source: Swift::String,
            isManifest: Swift::Bool
        ) {
            #expect(manifestIsPackageManifest(Lint.Source.parsed(from: source, file: Lint.Source.Name(path))) == isManifest)
        }

        @Test
        func `an undeclared import is told at the start of a manifest without a package, and not for a nested package`() {
            var index = Lint.Source.Index()
            for (path, module) in [
                ("Sources/A/A.swift", "Other_Module"),
                ("Tests/Package@swift-6.3.swift", "PackageDescription"),
                ("Tests/Sources/B.swift", "Nested_Module"),
            ] as [(Lint.Source.Path, Swift::String)] {
                index.imports[path] = [.init(module: module, clauses: [], line: 1)]
            }
            let source = Lint.Source.parsed(from: "import PackageDescription", file: "Package.swift", index: index)
            let findings = Lint.Rule.`undeclared module import`.observe(source, .error).findings
            #expect(findings.map(\.location.line) == [1])
            #expect(findings.first?.message.contains("`Other_Module`") == true)
        }
    }
#endif
