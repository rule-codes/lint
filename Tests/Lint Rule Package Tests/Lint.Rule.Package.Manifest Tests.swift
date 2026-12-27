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
            #expect(isPackageManifest(Lint.Source.parsed(from: source, file: Lint.Source.Name(path))) == isManifest)
        }

        @Test
        func `an undeclared import is told at the start of a manifest without a package, and not for a nested package`() {
            var index = Lint.Source.Index()
            for (path, module) in [
                ("Sources/A/A.swift", "Other_Module"),
                ("Tests/Package@swift-6.3.swift", "PackageDescription"),
                ("Tests/Sources/B.swift", "Nested_Module"),
            ] as [(Path::Path, Swift::String)] {
                index.imports[path] = [.init(module: module, clauses: [], line: 1)]
            }
            let source = Lint.Source.parsed(from: "import PackageDescription", file: "Package.swift", index: index)
            let findings = Lint.Rule.`undeclared module import`.observe(source, .error).findings
            #expect(findings.map(\.location.line) == [1])
            #expect(findings.first?.message.contains("`Other_Module`") == true)
        }
    }

    extension `Lint.Rule.Package.Manifest Tests` {
        @Test
        func `what a manifest computes is left out of what it lists`() {
            let manifest = Self.manifest(
                #"""
                name: "a",
                traits: [.default(enabledTraits: ["A"]), .trait(name: "A", enabledTraits: ["B"]), .trait(name: "B", enabledTraits: ["A"]), .other(name: "C"), .trait(name: name)],
                dependencies: [
                    .package(path: "../b"),
                    .package(url: "https://github.com/x/C", from: "1.0.0"),
                    .package(url: "https://github.com/x/D", from: "1.0.0", traits: ["One", .trait(name: "Two"), computed]),
                    .package(url: "https://github.com/x/E", from: "1.0.0", traits: [.defaults, "One"]),
                ],
                products: [.library(name: "A", targets: ["A"])],
                targets: [
                    .target(name: "A", dependencies: ["B", computed, .plugin(name: "P"), .product(name: "C", package: "C")]),
                    .target(name: "B", dependencies: ["A"]),
                    .target(name: "\(computed)"),
                    .testTarget(name: "T", dependencies: ["A"]),
                ]
                """#
            )
            #expect(manifest.enabled([]) == ["A", "B"])
            #expect(manifest.implications == ["A": ["B"], "B": ["A"]])
            #expect(manifest.requests.keys.sorted() == ["c", "d", "e"])
            #expect(manifest.requests["c"]?.defaults == true)
            #expect(manifest.requests["d"]?.defaults == false)
            #expect(manifest.requests["d"]?.traits == ["One", "Two"])
            #expect(manifest.requests["e"]?.defaults == true)
            #expect(manifest.requests["e"]?.traits == ["One"])
            #expect(manifest.targets.keys.sorted() == ["A", "B"])
            #expect(manifest.targets["A"]?.count == 2)
            #expect(manifest.loads("c", enabled: []) == true)
            #expect(manifest.loads("p", enabled: []) == false)
        }

        @Test
        func `a package is read inside another call`() {
            let manifest = Lint.Rule.Package.Manifest(
                Parser.parse(source: #"let package = checked(Package(targets: [.target(name: "A")]))"#)
            )
            #expect(manifest.targets.keys.sorted() == ["A"])
        }

        @Test
        func `a source without a name is no manifest`() {
            let isManifest = isPackageManifest(Lint.Source.parsed(from: "import PackageDescription", file: ""))
            #expect(!isManifest)
        }

        @Test
        func `a manifest name among the sources is not judged`() {
            let source = Lint.Source.parsed(from: "import PackageDescription", file: "Sources/A/Package.swift")
            #expect(Lint.Rule.`undeclared module import`.observe(source, .error).applicability == .inapplicable)
        }

        @Test
        func `a computed target name declares no module`() {
            var index = Lint.Source.Index()
            index.imports["Sources/A/A.swift"] = [.init(module: "Other_Module", clauses: [], line: 1)]
            let source = Lint.Source.parsed(
                from: #"let package = Package(name: "a", targets: [.target(name: "Other \(word)")])"#,
                file: "Package.swift",
                index: index
            )
            #expect(Lint.Rule.`undeclared module import`.observe(source, .error).findings.count == 1)
        }
    }
#endif
