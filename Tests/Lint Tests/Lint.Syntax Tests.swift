import Lint
import Lint_Place
import SwiftParser
import SwiftSyntax
import Testing

enum `Lint.Syntax Tests` {}

extension `Lint.Syntax Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Syntax Tests`.Test {
    @Suite struct Identifier {}

    @Suite struct `If Config` {}

    @Suite struct Scope {}
}

extension `Lint.Syntax Tests`.Test.Identifier {
    @Test
    func `A name splits into lowercased words, an acronym as one word`() {
        #expect(Lint.Syntax.Identifier.words(of: "readerIndex") == ["reader", "index"])
        #expect(Lint.Syntax.Identifier.words(of: "URLPath") == ["url", "path"])
        #expect(Lint.Syntax.Identifier.words(of: "sha256Digest") == ["sha256", "digest"])
        #expect(Lint.Syntax.Identifier.words(of: "push") == ["push"])
    }

    @Test
    func `Matched pair of backticks is stripped`() {
        #expect(Lint.Syntax.Identifier.unescaped("`Protocol`") == "Protocol")
    }

    @Test
    func `Text with no backticks is returned unchanged`() {
        #expect(Lint.Syntax.Identifier.unescaped("Protocol") == "Protocol")
    }

    @Test
    func `One-sided leading backtick is returned unchanged`() {
        #expect(Lint.Syntax.Identifier.unescaped("`Protocol") == "`Protocol")
    }

    @Test
    func `One-sided trailing backtick is returned unchanged`() {
        #expect(Lint.Syntax.Identifier.unescaped("Protocol`") == "Protocol`")
    }

    @Test
    func `Single backtick character is returned unchanged`() {
        #expect(Lint.Syntax.Identifier.unescaped("`") == "`")
    }
}

extension `Lint.Syntax Tests`.Test.`If Config` {
    @Test
    func `Nested if config inside if config is flattened all the way down`() {
        let source = """
            #if os(Linux)
            #if arch(x86_64)
            let a = 1
            #endif
            #endif
            let b = 2
            """
        let tree = Parser.parse(source: source)
        let flattened = Lint.Syntax.Conditional.statements(tree.statements)
        #expect(flattened.count == 2)
    }

    @Test
    func `Member position if config is spliced into the member list`() {
        let source = """
            struct Foo {
                #if os(Linux)
                func f() {}
                #endif
                var x: Int = 0
            }
            """
        let tree = Parser.parse(source: source)
        guard
            let structDecl = findFirstNode(in: Syntax(tree), as: { $0.as(StructDeclSyntax.self) })
        else {
            Issue.record("expected a StructDeclSyntax")
            return
        }
        let members = Lint.Syntax.Conditional.members(structDecl.memberBlock)
        #expect(members.count == 2)
    }

    @Test
    func `Non if config members are kept as-is`() {
        let source = """
            struct Foo {
                var x: Int = 0
                var y: Int = 0
            }
            """
        let tree = Parser.parse(source: source)
        guard
            let structDecl = findFirstNode(in: Syntax(tree), as: { $0.as(StructDeclSyntax.self) })
        else {
            Issue.record("expected a StructDeclSyntax")
            return
        }
        let members = Lint.Syntax.Conditional.members(structDecl.memberBlock)
        #expect(members.count == 2)
    }
}

extension `Lint.Syntax Tests`.Test.Scope {
    @Test
    func `Type declared at file scope is top level`() {
        let source = "struct Foo {}"
        let tree = Parser.parse(source: source)
        guard
            let structDecl = findFirstNode(in: Syntax(tree), as: { $0.as(StructDeclSyntax.self) })
        else {
            Issue.record("expected a StructDeclSyntax")
            return
        }
        #expect(Lint.Syntax.Scope.isTopLevel(structDecl))
    }

    @Test
    func `A node that stands in no file is not top level`() throws {
        let tree = Parser.parse(source: "struct Foo {}")
        let type = try #require(tree.statements.first?.item.as(StructDeclSyntax.self))
        #expect(!Lint.Syntax.Scope.isTopLevel(type.detached))
        #expect(!Lint.Syntax.Scope.isTopLevel(tree))
    }

    @Test
    func `Type nested inside a function body is not top level`() {
        let source = """
            func f() {
                struct Foo {}
            }
            """
        let tree = Parser.parse(source: source)
        guard
            let structDecl = findFirstNode(in: Syntax(tree), as: { $0.as(StructDeclSyntax.self) })
        else {
            Issue.record("expected a StructDeclSyntax")
            return
        }
        #expect(!Lint.Syntax.Scope.isTopLevel(structDecl))
    }

    @Test
    func `Type nested inside a file scope if config is still top level`() {
        let source = """
            #if os(Linux)
            struct Foo {}
            #endif
            """
        let tree = Parser.parse(source: source)
        guard
            let structDecl = findFirstNode(in: Syntax(tree), as: { $0.as(StructDeclSyntax.self) })
        else {
            Issue.record("expected a StructDeclSyntax")
            return
        }
        #expect(Lint.Syntax.Scope.isTopLevel(structDecl))
    }

    @Test
    func `Type nested inside an extension body is not top level`() {
        let source = """
            extension Outer {
                struct Foo {}
            }
            """
        let tree = Parser.parse(source: source)
        guard
            let structDecl = findFirstNode(in: Syntax(tree), as: { $0.as(StructDeclSyntax.self) })
        else {
            Issue.record("expected a StructDeclSyntax")
            return
        }
        #expect(!Lint.Syntax.Scope.isTopLevel(structDecl))
    }

    @Test
    func `Type nested inside a closure body is not top level`() {
        let source = """
            let f = {
                struct Foo {}
            }
            """
        let tree = Parser.parse(source: source)
        guard
            let structDecl = findFirstNode(in: Syntax(tree), as: { $0.as(StructDeclSyntax.self) })
        else {
            Issue.record("expected a StructDeclSyntax")
            return
        }
        #expect(!Lint.Syntax.Scope.isTopLevel(structDecl))
    }
}

private func findFirstNode<T: SyntaxProtocol>(
    in node: Syntax,
    as cast: (Syntax) -> T?
) -> T? {
    if let matched = cast(node) {
        return matched
    }
    for child in node.children(viewMode: .sourceAccurate) {
        if let found = findFirstNode(in: child, as: cast) {
            return found
        }
    }
    return nil
}

extension `Lint.Syntax Tests`.Test.`If Config` {
    @Test
    func `a clause without code gives no statement and no member`() throws {
        let tree = Parser.parse(source: "#if A\n#else\nlet a = 1\n#endif\nstruct B {\n#if A\n#else\nlet b = 1\n#endif\n}")
        #expect(Lint.Syntax.Conditional.statements(tree.statements).first?.trimmedDescription == "let a = 1")
        let type = try #require(tree.statements.last?.item.as(StructDeclSyntax.self))
        #expect(Lint.Syntax.Conditional.members(type.memberBlock).map(\.trimmedDescription) == ["let b = 1"])
    }
}

extension `Lint.Syntax Tests`.Test.Identifier {
    @Test(
        arguments: [
            ("", []), ("_", []), ("_a", ["a"]), ("a_b", ["a", "b"]), ("a b!", ["a", "b"]), ("ABCd", ["ab", "cd"]), ("aB", ["a", "b"]),
            ("AB", ["ab"]), ("AB_", ["ab"]), ("iPhone15Pro", ["i", "phone15", "pro"]),
        ] as [(Swift::String, [Swift::String])]
    )
    func `a word ends at a capital and at every sign that is no letter or digit`(name: Swift::String, words: [Swift::String]) {
        #expect(Lint.Syntax.Identifier.words(of: name) == words)
    }

    @Test
    func `two backticks hold an empty name`() {
        #expect(Lint.Syntax.Identifier.unescaped("``").isEmpty)
    }
}
