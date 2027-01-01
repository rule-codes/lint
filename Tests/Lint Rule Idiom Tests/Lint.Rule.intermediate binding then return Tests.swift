#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Idiom

    extension `Lint.Rule Tests` {
        @Suite
        struct `intermediate binding then return Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`intermediate binding then return Tests` {
        static func findings(in source: String, file: String = "test.swift") -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name(file))
            return Lint.Rule.`intermediate binding then return`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`intermediate binding then return Tests`.Unit {
        @Test
        func `let then return same identifier is flagged`() {
            let source = """
                func op() -> Int {
                    let result = compute()
                    return result
                }
                """
            let findings = `Lint.Rule Tests`.`intermediate binding then return Tests`.findings(in: source)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "intermediate binding then return")
            }
        }
    }

    extension `Lint.Rule Tests`.`intermediate binding then return Tests`.`Edge Case` {
        @Test
        func `var binding is NOT flagged`() {
            let source = """
                func op() -> Int {
                    var result = compute()
                    result.mutate()
                    return result
                }
                """
            let findings = `Lint.Rule Tests`.`intermediate binding then return Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `explicit type annotation is NOT flagged`() {
            let source = """
                func op() -> Foo {
                    let result: Foo = compute()
                    return result
                }
                """
            let findings = `Lint.Rule Tests`.`intermediate binding then return Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `multi-use binding is NOT flagged`() {
            let source = """
                func op() -> Int {
                    let result = compute()
                    use(result)
                    return result
                }
                """
            let findings = `Lint.Rule Tests`.`intermediate binding then return Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `return of different expression is NOT flagged`() {
            let source = """
                func op() -> Int {
                    let local = compute()
                    return other(local)
                }
                """
            let findings = `Lint.Rule Tests`.`intermediate binding then return Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`intermediate binding then return Tests`.`Edge Case` {
        @Test(arguments: [
            "var a = f(); return a", "let a = f(), b = g(); return a", "let (a, b) = f(); return a", "let a: Int; return a", "let a; return a",
            "let a = f(); return", "let a = f(); a", "let a = f(); return b", "let a = f(); return a.b", "f(); return a", "let a = f()",
            "nonisolated(unsafe) let a = f(); return a", "unowned let a = f(); return a", "@preconcurrency let a = f(); return a",
        ])
        func `anything but one plain let returned at once is none`(body: String) {
            #expect(`Lint.Rule Tests`.`intermediate binding then return Tests`.findings(in: "func op() -> Int { \(body) }").isEmpty)
        }

        @Test
        func `the finding is at the let, wherever the pair stands in the body`() {
            let findings = `Lint.Rule Tests`.`intermediate binding then return Tests`.findings(in: "func op() -> Int { log(); let a = f(); return a }")
            #expect(findings.map(\.location.column) == [27])
        }
    }
#endif
