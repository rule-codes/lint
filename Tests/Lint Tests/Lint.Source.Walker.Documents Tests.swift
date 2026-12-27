import File_System
import Foundation
import Glob
import Lint_Place
import SwiftParser
import Testing

@testable import Lint

extension `Lint.Source.Walker Tests`.Test.Integration {
    @Test(.timeLimit(.minutes(1)))
    func `documents(under:) lists every markdown file, catalogs included, outside build state`() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("walker-documents-\(UUID().uuidString)")
        let root = try File.Path(directory.path)
        defer { File.Path.Temporary.remove(root) }
        let files = [
            "README.md", "Docs/Diagnostics.md", "Sources/Core/Core.docc/Core.md",
            ".build/checkouts/dependency/README.md", "Sources/Core/Value.swift",
        ]
        for file in files {
            let path = root / (try File.Path(file))
            try File.Directory(path.parent!).create.recursive()
            try File(path).write.atomic("x")
        }
        #expect(try Lint.Source.Walker.documents(under: root) == ["README.md", "Docs/Diagnostics.md", "Sources/Core/Core.docc/Core.md"])
    }
}

extension `Lint.Source.Walker Tests`.Test.Integration {
    @Test(.timeLimit(.minutes(1)))
    func `packages(under:) lists each folder holding a nested package manifest, outside build state`() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("walker-packages-\(UUID().uuidString)")
        let root = try File.Path(directory.path)
        defer { File.Path.Temporary.remove(root) }
        let files = [
            "Package.swift": "let package = Package(name: \"Root\")",
            "example-app/Package.swift": "let package = Package(name: \"App\")",
            "Tests/Fixture/Package.swift": "let package = Package(name: \"Fixture\")",
            "Sources/Core/Package.swift": "struct Package {}",
            ".build/checkouts/dependency/Package.swift": "let package = Package(name: \"Dependency\")",
        ]
        for (file, source) in files {
            let path = root / (try File.Path(file))
            try File.Directory(path.parent!).create.recursive()
            try File(path).write.atomic(source)
        }
        #expect(try Lint.Source.Walker.packages(under: root) == ["example-app", "Tests/Fixture"])
    }
}

extension `Lint.Source.Walker Tests`.Test.`Edge Case` {
    @Test
    func `one Swift file is its own only path, and holds no package or document`() throws {
        let file: File.Path = "/tmp/lint/Sources/Core/Value.swift"
        #expect(try Lint.Source.Walker.paths(under: file).map(\.portable) == ["Value.swift"])
        #expect(try Lint.Source.Walker.packages(under: file).isEmpty)
        #expect(try Lint.Source.Walker.documents(under: file).isEmpty)
    }

    @Test(.timeLimit(.minutes(1)))
    func `a folder that is not there fails every search`() throws {
        let root = try File.Path.Temporary.unique(prefix: "lint-walker-", key: "missing", suffix: "")
        #expect(throws: Glob.Error.self) { try Lint.Source.Walker.paths(under: root) }
        #expect(throws: Glob.Error.self) { try Lint.Source.Walker.packages(under: root) }
        #expect(throws: Glob.Error.self) { try Lint.Source.Walker.documents(under: root) }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a manifest that cannot be read bounds no nested package`() throws {
        let root = try File.Path.Temporary.unique(prefix: "lint-walker-", key: "broken", suffix: "")
        defer { File.Path.Temporary.remove(root) }
        try File.Directory(root / "inner").create.recursive()
        try File(root / "inner" / "value.swift").write.atomic("let a = 1")
        try File.System.Link.Symbolic.create(at: root / "inner" / "Package.swift", pointingTo: root / "missing.swift")
        #expect(try Lint.Source.Walker.packages(under: root).isEmpty)
        #expect(try Lint.Source.Walker.paths(under: root).map(\.portable).contains("inner/value.swift"))
    }

    @Test(arguments: [
        ("", false), ("let a = 1", false), ("// swift-format-ignore-file\nlet a = 1", true), ("// Note\nlet a = 1", false),
        ("let a = 1 // swift-format-ignore-file", false), ("/* swift-format-ignore-file */ let a = 1", false),
    ])
    func `a file is generated when a line above its code says so`(source: Swift.String, generated: Swift.Bool) {
        #expect(Lint.Source.Walker.isGenerated(Parser.parse(source: source)) == generated)
    }
}
