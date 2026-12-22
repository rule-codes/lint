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
    }
#endif
