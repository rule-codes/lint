import Lint
import Lint_Place
import SwiftSyntax
import Testing

@Suite struct `Lint.Scope Tests` {

    @Test
    func `a record points at the node past its leading trivia`() throws {
        let source = Lint.Source.Parsed.fixture("// comment\nstruct A {\n    var b = 1\n}\n")
        let member = try #require(source.tree.statements.first?.item.as(StructDeclSyntax.self)?.memberBlock.members.first)
        let record = source.record(at: member, severity: .warning, identifier: "rule", message: "text")
        #expect(record.location.file.path == "Sources/Test/Test.swift")
        #expect(record.location.line == 3)
        #expect(record.location.column == 5)
        #expect(record.severity == .warning)
        #expect(record.identifier == "rule")
        #expect(record.message == "text")
    }

    @Test
    func `a record of a position keeps the position's line`() {
        let source = Lint.Source.Parsed.fixture("struct A {}\nstruct B {}\n")
        let record = source.record(at: source.tree.endPosition, severity: .error, identifier: "rule", message: "text")
        #expect(record.location.line == 3)
        #expect(record.location.column == 1)
        #expect(record.severity == .error)
    }
}
