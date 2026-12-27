import File_System
import Lint_Place
import Package
import Package_Manager_Model
import Path
import Testing
import URI

@testable import Lint

enum `Lint.File.Single.Extractor Tests` {}

extension `Lint.File.Single.Extractor Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.File.Single.Extractor Tests`.Test {
    @Suite struct Name {}
}

enum `Lint.File.Single Tests` {}

extension `Lint.File.Single Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.File.Single Tests`.Test {
    @Suite struct Canonicalize {}
}

extension `Lint.File.Single Tests`.Test.Canonicalize {
    @Test
    func `Dot consumerRoot resolves via cwd closure`() {
        let resolved = Lint.File.Single.canonicalize(
            consumerRoot: ".",
            currentWorkingDirectory: { "/workspace/swift-cardinal" }
        )
        #expect(resolved == "/workspace/swift-cardinal")
    }

    @Test
    func `Empty consumerRoot resolves via cwd closure`() {
        let resolved = Lint.File.Single.canonicalize(
            consumerRoot: "",
            currentWorkingDirectory: { "/workspace/swift-cardinal" }
        )
        #expect(resolved == "/workspace/swift-cardinal")
    }

    @Test
    func `Absolute path is returned unchanged`() {
        let resolved = Lint.File.Single.canonicalize(
            consumerRoot: "/workspace/swift-cardinal",
            currentWorkingDirectory: { "/workspace/elsewhere" }
        )
        #expect(resolved == "/workspace/swift-cardinal")
    }

    @Test
    func `Relative non-self path is returned unchanged`() {
        let resolved = Lint.File.Single.canonicalize(
            consumerRoot: "./Sources",
            currentWorkingDirectory: { "/workspace/elsewhere" }
        )
        #expect(resolved == "./Sources")
    }

    @Test
    func `Dot consumerRoot with cwd unavailable falls back to dot`() {

        let resolved = Lint.File.Single.canonicalize(
            consumerRoot: ".",
            currentWorkingDirectory: { nil }
        )
        #expect(resolved == ".")
    }
}

extension `Lint.File.Single.Extractor Tests`.Test.Name {
    @Test
    func `Sibling-package relative path uses path's own basename`() {
        let name = Lint.File.Single.Extractor.name(
            at: "../swift-fixture-linter-rules",
            consumerPackageRoot: File.Path(
                stringLiteral: "/workspace/swift-molecules/swift-cardinal"
            )
        )
        #expect(name == "swift-fixture-linter-rules")
    }

    @Test
    func `Absolute path uses path's own basename`() {
        let name = Lint.File.Single.Extractor.name(
            at: "/workspace/swift-compositions/swift-linter-rules",
            consumerPackageRoot: File.Path(
                stringLiteral: "/workspace/swift-molecules/swift-cardinal"
            )
        )
        #expect(name == "swift-linter-rules")
    }

    @Test
    func `Self-reference dot derives package name from consumer-root basename`() {
        let name = Lint.File.Single.Extractor.name(
            at: ".",
            consumerPackageRoot: File.Path(
                stringLiteral: "/workspace/swift-molecules/swift-cardinal"
            )
        )
        #expect(name == "swift-cardinal")
    }

    @Test
    func `Self-reference dot strips trailing slash from consumer-root`() {
        let name = Lint.File.Single.Extractor.name(
            at: ".",
            consumerPackageRoot: File.Path(
                stringLiteral: "/workspace/swift-molecules/swift-cardinal/"
            )
        )
        #expect(name == "swift-cardinal")
    }
}

extension `Lint.File.Single.Extractor Tests`.Test {
    @Test
    func `path dependency preserves SwiftPM path string`() throws(Lint.File.Single.Error) {
        let dependencies = try Lint.File.Single.Extractor.dependencies(
            from: """
                Lint.run(
                    dependencies: [
                        .package(path: "../swift-linter-rules", products: ["Linter Rules"]),
                    ]
                ) {}
                """,
            sourcePath: File.Path(stringLiteral: "/tmp/Lint.swift"),
            consumerPackageRoot: File.Path(stringLiteral: "/tmp/consumer")
        )

        #expect(dependencies.count == 1)
        #expect(dependencies.first?.source == .path("../swift-linter-rules"))
    }
}

extension `Lint.File.Single.Extractor Tests`.Test {
    private static func dependencies(_ call: Swift.String) throws(Lint.File.Single.Error) -> [Package.Dependency] {
        try Lint.File.Single.Extractor.dependencies(
            from: "Lint.run(dependencies: [\(call)]) {}",
            sourcePath: "/tmp/Lint.swift",
            consumerPackageRoot: "/tmp/consumer"
        )
    }

    @Test
    func `a URL dependency takes a version, a range or a branch, and its name from the URL`() throws {
        let from = try Self.dependencies(#".package(url: "https://example.com/rules.git", from: "1.2.0", products: ["Rules"])"#)
        #expect(from.map(\.name) == ["rules"])
        #expect(from.first?.products == ["Rules"])
        let range = try Self.dependencies(#".package(url: "https://example.com/rules/", "1.0.0"..<"2.0.0", products: ["Rules"])"#)
        #expect(range.map(\.name) == ["rules"])
        let bounds = try Self.dependencies(#".package(url: "https://example.com/rules", "1.0.0", "2.0.0", products: ["Rules"])"#)
        #expect(bounds == range.map { Package.Dependency(source: bounds[0].source, name: $0.name, products: $0.products) })
        let branch = try Self.dependencies(#".package(url: "https://example.com/rules", branch: "main", products: ["Rules"])"#)
        #expect(branch.first?.source != from.first?.source)
    }

    @Test(arguments: [
        (#".package(url: "https://example.com/rules", from: "one", products: ["Rules"])"#, "is not valid SemVer 2.0.0"),
        (#".package(url: "https://example.com/rules", from: "1.0.0 ", products: ["Rules"])"#, "trailing characters"),
        (#".package(url: "https://example.com/rules", products: ["Rules"])"#, "requires `from:`, `branch:`"),
        (#".package(url: "https://example.com/rules", branch: "a..b", products: ["Rules"])"#, "is not a Git branch name"),
        (#".package(path: "../rules", exact: "1.0.0", products: ["Rules"])"#, "unexpected `exact` argument"),
        (#".package(path: "../rules")"#, "requires a non-empty `products:` argument"),
        (#".package(products: ["Rules"])"#, "requires either `path:` or `url:` argument"),
        (#".package(path: root, products: ["Rules"])"#, "expected string literal"),
        (#".package(path: "../\(name)", products: ["Rules"])"#, "no interpolation"),
        (#".package(path: "../rules", products: names)"#, "expected array literal"),
        (#".package(path: "", products: ["Rules"])"#, "carries an invalid path"),
        (#".package(url: "https://exa mple.com/rules", from: "1.0.0", products: ["Rules"])"#, "carries an invalid URI"),
        (#".package(url: "https://example.com/rules", "1.0.0"..."2.0.0", products: ["Rules"])"#, "expected string literal"),
        (#".target(name: "Rules")"#, "expected `.package(...)` call"),
        ("rules", "is not a function call"),
    ])
    func `a dependency that is not a literal package call is refused with its reason`(call: Swift.String, reason: Swift.String) {
        #expect {
            try Self.dependencies(call)
        } throws: { error in
            guard case Lint.File.Single.Error.malformedPackageCall(_, let description) = error else { return false }
            return description.contains(reason)
        }
    }
}

extension `Lint.File.Single.Extractor Tests`.Test.Name {
    @Test
    func `a root without a last component is named by its path`() {
        #expect(Lint.File.Single.Extractor.name(at: "/", consumerPackageRoot: "/tmp/consumer") == "/")
        #expect(Lint.File.Single.Extractor.name(at: ".", consumerPackageRoot: "/") == "/")
        #expect(Lint.File.Single.Eval.pathIdentity("/") == "lint")
    }
}

extension `Lint.File.Single.Extractor Tests`.Test.Name {
    @Test
    func `a URL without a slash is its own name`() throws {
        #expect(try Lint.File.Single.Extractor.name(at: URI("rules.git")) == "rules")
        #expect(try Lint.File.Single.Extractor.name(at: URI("https://example.com/rules.git//")) == "rules")
    }
}

extension `Lint.File.Single.Extractor Tests`.Test.`Edge Case` {
    @Test(arguments: [
        ("import Lint_Engine", "no top-level Lint.run(...) call"),
        ("Lint.run { .enable(.rule) }", "has no `dependencies:` argument"),
        ("Lint.run(dependencies: shared) {}", "is not a literal array; got `shared`"),
    ])
    func `a source without a literal list of dependencies is refused with its reason`(source: Swift.String, reason: Swift.String) {
        #expect {
            try Lint.File.Single.Extractor.dependencies(from: source, sourcePath: "/tmp/Lint.swift", consumerPackageRoot: "/tmp/consumer")
        } throws: { error in
            guard case Lint.File.Single.Error.dependenciesNotFound("/tmp/Lint.swift", let description) = error else { return false }
            return description.contains(reason)
        }
    }
}
