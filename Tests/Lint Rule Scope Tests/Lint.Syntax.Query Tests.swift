import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Scope
    import Lint_Rule_Test_Support
    import SwiftSyntax
    import Testing

    @Suite
    struct `Lint.Syntax.Query Tests` {

        @Test
        func `collect finds matching nodes and respects skipping`() {
            let source = Lint.Source.parsed(
                from: """
                    func outer() throws {
                        try a()
                        let f = { try b() }
                        try? c()
                    }
                    """
            )
            let tries = Lint.Syntax.collect(
                TryExprSyntax.self,
                in: source.tree,
                skipping: { $0.is(ClosureExprSyntax.self) },
                where: { $0.questionOrExclamationMark == nil }
            )
            #expect(tries.count == 1)
        }

        @Test
        func `contains and first respect root exclusion in skipping`() {
            let source = Lint.Source.parsed(
                from: """
                    let f = {
                        try a()
                        let g = { try b() }
                    }
                    """
            )
            let outerClosure = Lint.Syntax.first(ClosureExprSyntax.self, in: source.tree)
            #expect(outerClosure != nil)
            if let outerClosure {
                let hasDirectTry = Lint.Syntax.contains(
                    TryExprSyntax.self,
                    in: outerClosure,
                    skipping: { $0.is(ClosureExprSyntax.self) }
                )
                #expect(hasDirectTry)
            }
        }

        @Test
        func `Lint.Source.Parsed.record and records emit Diagnostic.Record`() {
            let source = Lint.Source.parsed(
                from: """
                    func a() {}
                    func b() {}
                    """,
                file: "Sample.swift"
            )
            let records = source.records(
                for: FunctionDeclSyntax.self,
                severity: .warning,
                identifier: "test-rule",
                message: { "found \($0.name.text)" }
            )
            #expect(records.count == 2)
            #expect(records[0].identifier == "test-rule")
            #expect(records[0].message == "found a")
            #expect(records[1].message == "found b")
        }

        @Test
        func `records of one message are made for every node of the type`() {
            let source = Lint.Source.parsed(from: "func a() {}\nfunc b() {}")
            let own = source.records(for: FunctionDeclSyntax.self, severity: .note, identifier: "test-rule", message: "found")
            #expect(own.map(\.message) == ["found", "found"])
            let same = Lint.Syntax.records(
                for: FunctionDeclSyntax.self,
                in: source,
                severity: .note,
                identifier: "test-rule",
                message: "found"
            )
            #expect(same == own)
            let named = Lint.Syntax.records(
                for: FunctionDeclSyntax.self,
                in: source,
                severity: .note,
                identifier: "test-rule",
                message: { $0.name.text }
            )
            #expect(named.map(\.message) == ["a", "b"])
            #expect(Lint.Syntax.collect(FunctionDeclSyntax.self, in: source.tree).count == 2)
            #expect(!Lint.Syntax.contains(ClosureExprSyntax.self, in: source.tree))
        }
    }

    extension `Lint.Syntax.Query Tests` {
        @Test(arguments: [("Sendable", "Sendable"), ("Swift.Sendable", "Sendable"), ("Array<Int>", "Array"), ("(Int, Int)", nil), ("[Int]", nil)])
        func `the leaf of a type is its last name, and a type without a name has none`(type: Swift::String, leaf: Swift::String?) {
            let source = Lint.Source.parsed(from: "let a: \(type)")
            let annotation = Lint.Syntax.first(TypeAnnotationSyntax.self, in: source.tree)
            #expect(annotation.map { Lint.Syntax.leaf(of: $0.type) } == .some(leaf))
        }

        @Test
        func `the first match ends the search`() {
            let source = Lint.Source.parsed(from: "func a() {}\nfunc b() {}")
            #expect(Lint.Syntax.first(FunctionDeclSyntax.self, in: source.tree)?.name.text == "a")
            let nested = Lint.Source.parsed(from: "struct A { func a() {} }\nfunc b() {}")
            let outside = Lint.Syntax.first(FunctionDeclSyntax.self, in: nested.tree, skipping: { $0.is(StructDeclSyntax.self) })
            #expect(outside?.name.text == "b")
        }
    }

    extension `Lint.Syntax.Query Tests` {
        @Test(arguments: [("Sendable", false), ("@unchecked Sendable", true), ("@preconcurrency Sendable", false), ("@preconcurrency @unchecked Sendable", true)])
        func `a conformance is unchecked by its attribute alone`(conformance: Swift::String, unchecked: Bool) {
            let source = Lint.Source.parsed(from: "class A: \(conformance) {}")
            let inherited = Lint.Syntax.first(InheritedTypeSyntax.self, in: source.tree)
            #expect(inherited.map(Lint.Syntax.isUnchecked) == unchecked)
            #expect(inherited.map(Lint.Syntax.isSendable) == true)
        }
    }
#endif
