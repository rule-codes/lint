import File_System
import Lint_Place
import Testing

@testable import Lint

extension `Lint.File.Single Tests`.Test {
    @Suite
    struct Detection {
        @Suite struct `Edge Case` {}
    }
}

extension `Lint.File.Single Tests`.Test.Detection.`Edge Case` {
    @Test
    func `tools version header is found with LF and CRLF line endings`() {
        let header = "// swift-linter-tools-version: 6.4"
        #expect(Lint.File.Single.Detection.hasMagicComment(in: "\(header)\nimport Lint_Engine\n"))
        #expect(Lint.File.Single.Detection.hasMagicComment(in: "\(header)\r\nimport Lint_Engine\r\n"))
        #expect(!Lint.File.Single.Detection.hasMagicComment(in: "import Lint_Engine\r\n"))
    }
}

extension `Lint.File.Single Tests`.Test.Detection.`Edge Case` {
    @Test(arguments: [
        ("// swift-linter-tools-version: 6.4 \t", true),
        ("// swift-linter-tools-version:\t6.4", true),
        ("// swift-linter-tools-version:6.4.1", true),
        ("// swift-linter-tools-version: 6.4 or later", false),
        ("// swift-linter-tools-version: latest", false),
        ("// swift-linter-tools-version:", false),
        ("// note: swift-linter-tools-version: 6.4", false),
    ])
    func `a header counts when a version stands alone behind its first colon`(line: Swift.String, counts: Swift.Bool) {
        #expect(Lint.File.Single.Detection.hasMagicComment(in: line) == counts)
    }

    @Test
    func `a header counts in the first thirty lines only`() {
        let header = "// swift-linter-tools-version: 6.4"
        func source(before count: Swift.Int) -> Swift.String { Swift.String(repeating: "\n", count: count) + header }
        #expect(Lint.File.Single.Detection.hasMagicComment(in: source(before: 29)))
        #expect(!Lint.File.Single.Detection.hasMagicComment(in: source(before: 30)))
        #expect(!Lint.File.Single.Detection.hasMagicComment(in: source(before: 31)))
    }

    @Test
    func `a Lint.swift without a header and a folder of that name are not detected`() throws {
        let root = try File.Path.Temporary.unique(prefix: "lint-detection-", key: "none", suffix: "")
        defer { File.Path.Temporary.remove(root) }
        try File.Directory(root / "folder" / "Lint.swift").create.recursive()
        #expect(Lint.File.Single.Detection.detect(at: root / "folder") == nil)
        try File(root / "Lint.swift").write.atomic("import Lint_Engine\n")
        #expect(Lint.File.Single.Detection.detect(at: root) == nil)
    }
}
