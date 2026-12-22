import Lint
import SwiftParser
import SwiftSyntax
import Testing

@Suite struct `Lint.Scope.Declaration Tests` {

    private static func identities(_ source: Swift.String) -> [Swift.String] {
        Parser.parse(source: source).tokens(viewMode: .sourceAccurate).filter { $0.text == "marker" }
            .map { Lint.Scope.Declaration.identity(of: $0) }
    }

    @Test(arguments: [
        ("marker()", "(top level)"),
        ("struct A { func `run`(at place: Int, _ other: Int) { marker() } }", "A.run(at:_:)"),
        ("extension A.B { init(value: Int) { marker() } }", "A.B.init(value:)"),
        ("enum A { subscript(index: Int) -> Int { marker() } }", "A.subscript(index:)"),
        ("class A { deinit { marker() } }", "A.deinit"),
        ("actor A { var size: Int { marker() } }", "A.size"),
        ("protocol A { func run(_ value: marker) }", "A.run(_:)"),
        ("let (a, b) = marker()", "(top level)"),
    ])
    func `the identity of a node is the path of its declarations`(source: Swift.String, identity: Swift.String) {
        #expect(Self.identities(source) == [identity])
    }

    @Test
    func `a type is qualified by the types around it`() throws {
        let tree = Parser.parse(source: "extension A.B { struct C { let d = 1 } }")
        let outer = try #require(tree.statements.first?.item.as(ExtensionDeclSyntax.self))
        let inner = try #require(outer.memberBlock.members.first?.decl.as(StructDeclSyntax.self))
        let member = try #require(inner.memberBlock.members.first)
        #expect(Lint.Scope.Declaration.qualified(type: Syntax(inner)) == "A.B.C")
        #expect(Lint.Scope.Declaration.qualified(type: Syntax(member)) == nil)
        #expect(Lint.Scope.Declaration.component(type: Syntax(outer)) == "A.B")
    }

    @Test(arguments: [
        ("A", "A", "A"),
        ("A.`B`", "A.B", "B"),
        ("A.B?", "A.B?", "B"),
        ("inout A.B!", "inout A.B!", "B"),
        ("[A]", "[A]", "[A]"),
    ])
    func `a type has its written name and its leaf`(source: Swift.String, name: Swift.String, leaf: Swift.String) throws {
        let function = try #require(
            Parser.parse(source: "func run(value: \(source)) {}").statements.first?.item.as(FunctionDeclSyntax.self)
        )
        let type = try #require(function.signature.parameterClause.parameters.first?.type)
        #expect(Lint.Scope.Declaration.name(type: type) == name)
        #expect(Lint.Scope.Declaration.leaf(type) == leaf)
    }
}
