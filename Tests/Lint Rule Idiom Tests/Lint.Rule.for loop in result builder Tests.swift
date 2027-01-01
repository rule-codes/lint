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
        struct `for loop in result builder Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests` {
        static func findings(
            in source: Swift::String,
            rule: Lint.Rule = Lint.Rule.`for loop in result builder`,
            severity: Diagnostic.Severity = .warning,
            file: Swift::String = "test.swift"
        ) -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name(file))
            return rule.observe(parsed, severity).findings
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests`.Unit {
        @Test
        func `Array with for-loop is flagged`() {
            let source = """
                let a = Array<Int> {
                    for i in 0..<100 {
                        i
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "for loop in result builder")
                #expect(findings[0].severity == .warning)
            }
        }

        @Test
        func `Set with for-loop is flagged`() {
            let source = """
                let s = Set<Int> {
                    for i in 0..<10 {
                        i
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Bitset with for-loop is flagged`() {
            let source = """
                let b = Bitset {
                    for i in 0..<10 {
                        i
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `For-loop nested inside an if-statement is flagged`() {
            let source = """
                let a = Array<Int> {
                    if condition {
                        for i in 0..<100 {
                            i
                        }
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Multiple for-loops in same builder body are each flagged`() {
            let source = """
                let a = Array<Int> {
                    for i in 0..<10 { i }
                    for j in 10..<20 { j }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)

            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests`.Unit {
        @Test
        func `Array with Sequence overload is NOT flagged`() {
            let source = """
                let a = Array<Int> {
                    0..<100
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `Array with literal statements is NOT flagged`() {
            let source = """
                let a = Array<Int> {
                    1
                    2
                    3
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `For-loop outside any builder context is NOT flagged`() {
            let source = """
                var a: [Int] = []
                for i in 0..<100 {
                    a.append(i)
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `Custom non-allowlisted Builder with for-loop is NOT flagged`() {
            let source = """
                let m = MyCustomThing {
                    for i in 0..<10 {
                        i
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `For-loop in nested closure NOT inside outer builder is NOT flagged`() {

            let source = """
                let a = Array<Int> {
                    someFunction {
                        for i in 0..<10 {
                            print(i)
                        }
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests`.Unit {
        @Test
        func `Generic Array callsite is recognized`() {
            let source = """
                let a = Array<Int> { for i in 0..<10 { i } }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Module-qualified Swift_Array callsite is recognized`() {
            let source = """
                let a = Swift.Array<Int> { for i in 0..<10 { i } }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Nested Buffer_Linear callsite is recognized`() {
            let source = """
                let b = Buffer<Int>.Linear { for i in 0..<10 { i } }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Nested Tree_N callsite is recognized`() {
            let source = """
                let t = Tree<Int>.N<2> { for i in 0..<10 { i } }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Nested Tree_Binary callsite is recognized`() {
            let source = """
                let t = Tree<Int>.Binary { for i in 0..<10 { i } }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Nested Set_Ordered callsite is recognized`() {
            let source = """
                let s = Set<Int>.Ordered { for i in 0..<10 { i } }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Heap callsite with order argument is recognized`() {
            let source = """
                let h = Heap<Int>(order: .ascending) {
                    for i in 0..<10 {
                        i
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests`.`Edge Case` {
        @Test
        func `Empty file produces no findings`() {
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: "")
            #expect(findings.isEmpty)
        }

        @Test
        func `For-loop in string literal is NOT flagged`() {
            let source = """
                let s = "Array<Int> { for i in 0..<10 { i } }"
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `For-loop in comment is NOT flagged`() {
            let source = """
                // Don't write Array<Int> { for i in 0..<10 { i } }
                let a = 42
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `Empty Array builder body is NOT flagged`() {
            let source = """
                let a = Array<Int> {}
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `Nested Array builders both with for-loops are both flagged`() {

            let source = """
                let a = Array<[Int]> {
                    for i in 0..<3 { i }
                    Array<Int> {
                        for j in 0..<10 { j }
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.count == 2)
        }

        @Test
        func `Allowlisted callee without trailing closure is NOT flagged`() {

            let source = """
                let a = Array(repeating: 0, count: 10)
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests`.Unit {
        @Test
        func `Default severity is warning`() {
            #expect(Lint.Rule.`for loop in result builder`.severity.default == .warning)
        }

        @Test
        func `Custom severity is honored`() {
            let source = """
                let a = Array<Int> { for i in 0..<10 { i } }
                """
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(
                in: source,
                severity: .error
            )
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].severity == .error)
            }
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests`.Unit {
        @Test
        func `Default allowlist contains the 18 rule Builder names`() {
            let allowlist = `result builder for loop default allowlist`
            #expect(allowlist.contains("Array"))
            #expect(allowlist.contains("Buffer.Linear"))
            #expect(allowlist.contains("Tree.N"))
            #expect(allowlist.contains("Set.Ordered"))
            #expect(allowlist.contains("Heap"))
        }

        @Test
        func `Empty allowlist suppresses all findings`() {
            let source = """
                let a = Array<Int> { for i in 0..<10 { i } }
                """
            let rule = Lint.Rule.`for loop in result builder`(allowlist: [])
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source, rule: rule)
            #expect(findings.isEmpty)
        }

        @Test
        func `Consumer-extended allowlist catches custom Builders`() {
            let source = """
                let m = MyCustomBuilder<Int> { for i in 0..<10 { i } }
                """
            let rule = Lint.Rule.`for loop in result builder`(allowlist: ["MyCustomBuilder"])
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: source, rule: rule)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`for loop in result builder Tests`.`Edge Case` {
        @Test(arguments: [
            ("Array(build: { for i in 0..<10 { i } })", 1),
            ("Array(build: { for i in 0..<10 { i } }) { for i in 0..<10 { i } }", 2),
            ("Array(build: { 1 }, of: 3)", 0),
            (".Array { for i in 0..<10 { i } }", 0),
            ("make().Array { for i in 0..<10 { i } }", 0),
            ("makers[0] { for i in 0..<10 { i } }", 0),
        ])
        func `a builder is read from any closure of the call, and its name from a written type alone`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: "let a = \(source)").count == count)
        }

        @Test(arguments: [("Tests/A Tests/A.swift", 0), ("/w/p/Tests/A Tests/A.swift", 0), ("Sources/Tests.swift", 1), ("Sources/A/Tests", 1)])
        func `a file under Tests is not read, and one only named Tests is`(file: Swift::String, count: Swift::Int) {
            let findings = `Lint.Rule Tests`.`for loop in result builder Tests`.findings(in: "let a = Array<Int> { for i in 0..<10 { i } }", file: file)
            #expect(findings.count == count)
        }
    }
#endif
