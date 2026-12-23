import Lint
import Lint_Place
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

    private static let declarations = [
        "struct A {}", "class A {}", "enum A {}", "actor A {}", "protocol A {}", "extension A {}", "func a() {}", "init() {}",
        "deinit {}", "subscript(a: Int) -> Int { 0 }", "var a = 0", "typealias A = B", "associatedtype A", "macro a()", "import A",
    ]

    private static func kinds(where holds: (Syntax) -> Swift.Bool) -> [Swift.String] {
        declarations.filter { source in
            Parser.parse(source: "struct Outer { \(source) }").statements.first?.item.as(StructDeclSyntax.self)?
                .memberBlock.members.first.map { holds(Syntax($0.decl)) } ?? false
        }.map { $0.prefix { $0.isLetter }.description }
    }

    @Test
    func `each form takes its own kinds of declaration`() {
        #expect(Self.kinds { Lint.Scope.Declaration.nominal($0) != nil } == ["struct", "class", "enum", "actor"])
        #expect(Self.kinds { Lint.Scope.Declaration.type($0) != nil } == ["struct", "class", "enum", "actor", "protocol"])
        #expect(
            Self.kinds { Lint.Scope.Declaration.implementation($0) != nil } == ["struct", "class", "enum", "actor", "extension"]
        )
        #expect(Self.kinds { Lint.Scope.Declaration.isCallable($0) } == ["func", "init", "deinit", "subscript"])
        #expect(Self.kinds { Lint.Scope.Declaration.parameters(of: $0) != nil } == ["func", "init", "subscript"])
        #expect(
            Self.kinds { Lint.Syntax.Scope.opens($0) } == [
                "struct", "class", "enum", "actor", "protocol", "extension", "func", "init", "deinit", "subscript",
            ]
        )
    }

    @Test(arguments: [
        ("struct `A` {}", "`A`"),
        ("protocol A {}", "A"),
        ("extension A.`B`? {}", "A.`B`?"),
    ])
    func `a declaration is written as its source spells it`(source: Swift.String, written: Swift.String) throws {
        let statement = try #require(Parser.parse(source: source).statements.first)
        let group = try #require(Syntax(statement.item).asProtocol((any DeclGroupSyntax).self))
        #expect(Lint.Scope.Declaration.written(group) == written)
    }
}
