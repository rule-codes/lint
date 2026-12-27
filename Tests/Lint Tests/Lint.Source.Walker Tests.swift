import File_System
import Glob
import Lint_Place
import Testing

@testable import Lint

enum `Lint.Source.Walker Tests` {}

extension `Lint.Source.Walker Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension Lint.Rule {
    fileprivate static let `test fixture` = Lint.Rule(
        id: "test fixture",
        default: .warning,
        controls: [
            .init(
                id: "test fixture walker fires",
                source: "let value = 0",
                path: "Fixture.swift",
                expectation: .findings(1)
            )
        ],
        observe: Lint.Rule.measured { source, severity in
            [
                Diagnostic.Record(
                    location: Source.Location(
                        fileID: source.file.name.id,
                        filePath: source.file.name.path,
                        line: 1,
                        column: 1
                    ),
                    severity: severity,
                    identifier: "test fixture",
                    message: "fixture rule fired"
                )
            ]
        }
    )
}

extension `Lint.Source.Walker Tests`.Test {

    fileprivate static func fixtureRoot(
        testFile: Swift.String = #filePath
    ) throws(Path::Path.Error) -> File.Path {
        var components: [Swift.String] =
            testFile
            .split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" })
            .map(Swift.String.init)
        _ = components.popLast()
        _ = components.popLast()
        components.append("Fixtures")
        components.append("nested-package-fixture")
        return try File.Path(components.joined(separator: "/"))
    }
}

extension `Lint.Source.Walker Tests`.Test.Unit {
    @Test
    func `paths(under:) preserves production Package files and skips package subtrees`() throws(Path::Path.Error) {
        let root = try `Lint.Source.Walker Tests`.Test.fixtureRoot()
        let paths = Lint.Source.Walker.paths(under: root).map(\.portable)
        #expect(
            paths == [
                "Package.swift",
                "Sources/Outer/x.swift",
                "Sources/Package/Package.Name.swift",
                "Sources/Package/Package.swift",
                "Sources/Package/Product.Name.swift",
                "Sources/Package/Product.swift",
                "Sources/Package/Target.Name.swift",
                "Sources/Package/Target.swift",
                "Sources/Package/exports.swift",
                "Sources/Quoted/Package.swift",
                "Sources/Quoted/Value.swift",
            ]
        )
    }

    @Test
    func `a file the caller owns stays, also beneath the manifest of a nested package`() throws(Path::Path.Error) {
        let root = try `Lint.Source.Walker Tests`.Test.fixtureRoot()
        let alone = Swift.Set(Lint.Source.Walker.paths(under: root).map(\.portable))
        let owned: Path::Path = "Experiments/inner/Package.swift"
        let paths = Swift.Set(Lint.Source.Walker.paths(under: root, owning: [owned]).map(\.portable))

        #expect(paths.subtracting(alone) == ["Experiments/inner/Package.swift"])
        #expect(alone.isSubset(of: paths))
    }

    @Test
    func `an explicitly selected documentation root keeps its relative Swift inputs`() throws(Path::Path.Error) {
        let fixture = try `Lint.Source.Walker Tests`.Test.fixtureRoot()
        let directory: File.Path = "Sources/Outer/Outer.docc"
        let root = fixture.appending(directory)

        #expect(Lint.Source.Walker.paths(under: root).map(\.portable) == ["Example.swift"])
    }
}

extension `Lint.Source.Walker Tests`.Test.`Edge Case` {
    @Test(arguments: [
        "Outer.docc/Example.swift",
        "Sources/Outer/Outer.docc/Example.swift",
        "Sources/Outer/Outer.docc/Examples/Nested.swift",
        "Sources/Outer..docc/Example.swift",
    ])
    func `documentation directory components exclude descendant source`(
        _ path: Swift.String
    )
        throws(Path::Path.Error)
    {
        let relative = try File.Path(path)
        #expect(Lint.Source.Walker.isDocumentation(relative))
    }

    @Test(arguments: [
        "Sources/Package/Package.swift",
        "Sources/Outer/Outer.docc.swift",
        "Sources/Outer/Outer.docc",
        "Sources/Outer.docc.backup/Example.swift",
        "Sources/Outer.doccSuffix/Example.swift",
        "Sources/Outer.DOCC/Example.swift",
    ])
    func `near directory names and the final filename remain ordinary source`(
        _ path: Swift.String
    )
        throws(Path::Path.Error)
    {
        let relative = try File.Path(path)
        #expect(!Lint.Source.Walker.isDocumentation(relative))
    }

    @Test(arguments: [
        #"Sources\Outer\Outer.docc\Example.swift"#,
        #"Sources\Outer.docc\Nested/Example.swift"#,
        #"Sources/Outer.docc\Nested/Example.swift"#,
    ])
    func `backslashes follow the native path component contract`(
        _ path: Swift.String
    )
        throws(Path::Path.Error)
    {
        let relative = try File.Path(path)
        #if os(Windows)
            #expect(Lint.Source.Walker.isDocumentation(relative))
        #else
            #expect(!Lint.Source.Walker.isDocumentation(relative))
        #endif
    }

    @Test(arguments: [
        "import PackageDescription\nlet package = Package(name: \"Inner\")",
        "// swift-tools-version: 6.4\r\nimport PackageDescription\r\nlet package = makePackage()",
        "let package = Package(name: \"Incomplete Fixture\")",
        "import struct PackageDescription.Package\nlet package: Package = .init(name: \"Inner\")",
        "#if canImport(PackageDescription)\nimport PackageDescription\nlet package = Package(name: \"Inner\")\n#else\nlet package = Package(name: \"Other\")\n#endif",
        "#if os(Windows)\nlet value = 0\n#else\n#if canImport(PackageDescription)\nimport PackageDescription\nlet package = makePackage()\n#endif\n#endif",
    ])
    func `manifest syntax establishes a nested package boundary`(_ source: Swift.String) {
        #expect(Lint.Source.Walker.isPackageManifest(source))
    }

    @Test(arguments: [
        "public enum Package: Swift.Sendable {}",
        "extension Package { public enum Target {} }",
        "let example = \"import PackageDescription\\nlet package = Package(name: \\\"Inner\\\")\"",
        "// import PackageDescription\n// let package = Package(name: \"Inner\")\npublic enum Package {}",
        "struct Namespace { let package = Package(name: \"Value\") }",
        "#if os(Windows)\n#endif",
        "#if os(Windows)\n#else\nlet package = makePackage()\n#endif",
        "let package = 1",
        "let package: Package",
        "let other = Package(name: \"Value\")",
        "let (package, other) = (Package(name: \"Value\"), 1)",
        "func package() {}",
        "struct Namespace {\n#if os(Windows)\nlet package = Package(name: \"Value\")\n#endif\n}",
    ])
    func `ordinary source does not establish a nested package boundary`(_ source: Swift.String) {
        #expect(!Lint.Source.Walker.isPackageManifest(source))
    }
}

extension `Lint.Source.Walker Tests`.Test.Integration {
    @Test
    func `Lint.Run.run does not visit files inside a nested-package subtree`() throws(Lint.Run
        .Error)
    {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try `Lint.Source.Walker Tests`.Test.fixtureRoot()
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`test fixture`, paths: .all)
        }
        let findings = try Lint.Run.run(paths: [root], configuration: configuration)

        #expect(findings.count == 11)
        let paths = Set(findings.compactMap(\.record.location.file.path?.string))
        #expect(paths.contains(where: { $0.replacing("\\", with: "/").hasSuffix("/nested-package-fixture/Package.swift") }))
        #expect(paths.contains(where: { $0.replacing("\\", with: "/").hasSuffix("/Sources/Outer/x.swift") }))
        #expect(paths.filter { $0.replacing("\\", with: "/").contains("/Sources/Package/") }.count == 7)
        #expect(paths.contains(where: { $0.replacing("\\", with: "/").hasSuffix("/Sources/Quoted/Value.swift") }))
        #expect(paths.allSatisfy { !$0.replacing("\\", with: "/").contains("/Experiments/inner/") })
        #expect(paths.allSatisfy { !$0.replacing("\\", with: "/").contains("/Experiments/headerless/") })
        #expect(paths.allSatisfy { !$0.replacing("\\", with: "/").contains("/Experiments/conditional/") })
        #expect(paths.allSatisfy { !$0.replacing("\\", with: "/").contains("/Outer.docc/") })
    }
}

extension `Lint.Source.Walker Tests`.Test.Unit {
    @Test
    func `every pattern of the walk is what its text says`() throws(Glob.Error) {
        let patterns = Lint.Source.Walker.included + Lint.Source.Walker.excluded + Lint.Source.Walker.documentation + [Lint.Source.Walker.manifests]
        for pattern in patterns { #expect(try Glob.Pattern(pattern.raw) == pattern) }
        #expect(
            patterns.map(\.raw) == [
                "**/*.swift", "**/.build/**", "**/.swiftpm/**", "**/.benchmarks/**", "**/DerivedData/**", "**/Carthage/**", "**/Pods/**", "**/*.docc/**",
                "**/*.md", "**/Package.swift",
            ]
        )
    }
}
