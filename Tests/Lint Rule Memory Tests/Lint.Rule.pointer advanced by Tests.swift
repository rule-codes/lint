#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Memory

    extension `Lint.Rule Tests` {
        @Suite
        struct `pointer advanced by Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`pointer advanced by Tests` {
        static func findings(
            in source: Swift::String,
            file: Swift::String = "Sources/test.swift"
        )
            -> [Diagnostic.Record]
        {
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name(file))
            return Lint.Rule.`pointer advanced by`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`pointer advanced by Tests`.Unit {
        @Test
        func `unsafe advanced by call is flagged`() {
            let source = """
                func op(_ ptr: UnsafePointer<Int>, offset: Int) {
                    let next = unsafe ptr.advanced(by: offset)
                    use(next)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "pointer advanced by")
            }
        }

        @Test
        func `multiple unsafe advanced by calls each flagged`() {
            let source = """
                func op(_ ptr: UnsafePointer<Int>, a: Int, b: Int) {
                    let p1 = unsafe ptr.advanced(by: a)
                    let p2 = unsafe ptr.advanced(by: b)
                    use(p1, p2)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.count == 2)
        }
    }

    extension `Lint.Rule Tests`.`pointer advanced by Tests`.`Edge Case` {
        @Test
        func `Strideable advanced by without unsafe is NOT flagged`() {
            let source = """
                func op(_ range: Range<Int>) {
                    var i = range.lowerBound
                    while i < range.upperBound {
                        use(i)
                        i = i.advanced(by: 1)
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `unrelated method named advance is NOT flagged`() {
            let source = """
                func op(_ x: Foo) {
                    let next = x.removeFirst(1)
                    use(next)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `advanced without by label is NOT flagged`() {
            let source = """
                func op(_ x: Foo) {
                    let next = unsafe x.advanced(2)
                    use(next)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `pointer at typed primitive call is NOT flagged`() {
            let source = """
                func op(_ storage: Storage, slot: Int) {
                    let p = storage.pointer(at: slot)
                    use(p)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `unsafe advanced by under Tests path is NOT flagged`() {
            let source = """
                func op(_ ptr: UnsafePointer<Int>, n: Int) {
                    let next = unsafe ptr.advanced(by: n)
                    use(next)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(
                in: source,
                file: "Tests/Memory Tests/Memory Arithmetic Tests.swift"
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `last-resort unsafe advanced by with SAFETY comment is NOT flagged`() {
            let source = """
                func op(_ ptr: UnsafeMutableRawPointer, n: Int) {
                    // SAFETY: last resort — move-out semantics MutableSpan cannot express
                    let p = unsafe ptr.advanced(by: n)
                    use(p)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `last-resort unsafe advanced by with SAFETY comment then doc comment is NOT flagged`() {
            let source = """
                func op(_ ptr: UnsafeMutableRawPointer, n: Int) {
                    // SAFETY: last resort — move-out semantics MutableSpan cannot express
                    /// Advances past the header.
                    let p = unsafe ptr.advanced(by: n)
                    use(p)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `last-resort unsafe advanced by without SAFETY comment IS flagged`() {
            let source = """
                func op(_ ptr: UnsafeMutableRawPointer, n: Int) {
                    let p = unsafe ptr.advanced(by: n)
                    use(p)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `last-resort unsafe advanced by with WHY comment is NOT flagged`() {
            let source = """
                func op(_ ptr: UnsafeMutableRawPointer, n: Int) {
                    // WHY: MutableSpan cannot express move-out semantics here
                    let p = unsafe ptr.advanced(by: n)
                    use(p)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `unsafe advanced by under Experiments path is NOT flagged`() {
            let source = """
                func op(_ ptr: UnsafePointer<Int>, n: Int) {
                    let next = unsafe ptr.advanced(by: n)
                    use(next)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(
                in: source,
                file: "Experiments/Memory Arithmetic/Sandbox.swift"
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `unsafe advanced by under Examples path is NOT flagged`() {
            let source = """
                func op(_ ptr: UnsafePointer<Int>, n: Int) {
                    let next = unsafe ptr.advanced(by: n)
                    use(next)
                }
                """
            let findings = `Lint.Rule Tests`.`pointer advanced by Tests`.findings(
                in: source,
                file: "Examples/Memory Arithmetic/Demo.swift"
            )
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`pointer advanced by Tests`.`Edge Case` {
        @Test(arguments: [
            ("let a = unsafe p.advanced(by: 1)", 1), ("let a = p.advanced(by: 1)", 0), ("let a = unsafe advanced(by: 1)", 0), ("let a = unsafe p.moved(by: 1)", 0),
            ("let a = unsafe p.advanced(by: 1, of: 2)", 0), ("let a = unsafe p.advanced()", 0), ("let a = unsafe f(p.advanced(by: 1))", 1),
            ("struct A { let a = unsafe p.advanced(by: 1) }", 1), ("struct A { let a = p.advanced(by: 1) }", 0),
            ("struct A {\n    // WHY: a\n    let a = unsafe p.advanced(by: 1)\n}", 0), ("struct A {\n    // a\n    let a = unsafe p.advanced(by: 1)\n}", 1),
            ("unsafe f { p.advanced(by: 1) }", 0),
        ])
        func `pointer arithmetic is a call of advanced by inside its own unsafe expression`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: source).count == count, "\(source)")
        }

        @Test func `a module that declares an arithmetic type of the fleet may do pointer arithmetic`() {
            let source = "let a = unsafe p.advanced(by: 1)"
            func count(_ types: Swift::Set<Swift::String>) -> Swift::Int {
                Lint.Rule.`pointer advanced by`.observe(Lint.Source.parsed(from: source, file: "Sources/A/A.swift", types: types), .warning).findings.count
            }
            #expect(count(["Ordinal"]) == 0)
            #expect(count(["Other"]) == 1)
        }

        @Test(arguments: [("Tests", 0), ("Kit/Tests/A.swift", 0), ("Sources/Tests.swift", 1), ("Sources/MyTests/A.swift", 1), ("Kit/Examples/A.swift", 0)])
        func `a folder of tests, experiments or examples is left out at any depth`(file: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`pointer advanced by Tests`.findings(in: "let a = unsafe p.advanced(by: 1)", file: file).count == count, "\(file)")
        }
    }
#endif
