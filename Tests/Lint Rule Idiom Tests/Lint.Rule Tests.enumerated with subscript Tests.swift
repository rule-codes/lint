import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Idiom

    enum `Lint.Rule Tests` {}

    extension `Lint.Rule Tests` {
        @Suite
        struct `enumerated with subscript Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`enumerated with subscript Tests` {
        static func findings(in source: String, file: Lint.Source.Name = "test.swift") -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: file)
            return Lint.Rule.`enumerated with subscript`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`enumerated with subscript Tests`.Unit {
        @Test
        func `enumerated subscript pattern is flagged`() {
            let source = """
                func op(components: Path.Components) {
                    for (i, _) in components.enumerated() {
                        use(components[i])
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "enumerated with subscript")
            }
        }

        @Test
        func `self-qualified receiver matches unqualified subscript receiver`() {
            let source = """
                struct Reader {
                    var buffer: [Byte]
                    mutating func scan() {
                        for (i, _) in self.buffer.enumerated() {
                            use(buffer[i])
                        }
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `unqualified receiver matches self-qualified subscript receiver`() {
            let source = """
                struct Reader {
                    var buffer: [Byte]
                    mutating func scan() {
                        for (i, _) in buffer.enumerated() {
                            use(self.buffer[i])
                        }
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `interior trivia in the receiver does not defeat the match`() {
            let source = """
                func op(components: Path  .  Components) {
                    for (i, _) in components  .  enumerated() {
                        use(components[i])
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`enumerated with subscript Tests`.`Edge Case` {
        @Test
        func `enumerated without subscript-by-i is NOT flagged`() {
            let source = """
                func op(items: [Int]) {
                    for (i, e) in items.enumerated() {
                        use(i, e)
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `subscript by different identifier is NOT flagged`() {
            let source = """
                func op(items: [Int], j: Int) {
                    for (i, _) in items.enumerated() {
                        use(items[j])
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `forEach without enumerated is NOT flagged`() {
            let source = """
                func op(items: [Int]) {
                    items.forEach { use($0) }
                }
                """
            let findings = `Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`enumerated with subscript Tests`.`Edge Case` {
        @Test(arguments: [
            ("for (i, _) in a.b.enumerated() { use(a.b[i]) }", 1), ("for (i, _) in self.a.b.enumerated() { use(a.b[i]) }", 1),
            ("for (i, _) in a.b.enumerated() { use(a.c[i]) }", 0), ("for (i, _) in a.b.enumerated() { use(b[i]) }", 0),
            ("for x in items.enumerated() { use(items[x.offset]) }", 0), ("for (i, _, _) in items.enumerated() { use(items[i]) }", 0),
            ("for ((i, _), _) in items.enumerated() { use(items[i]) }", 0), ("for (i, _) in pairs { use(pairs[i]) }", 0),
            ("for (i, _) in zip(a, b) { use(a[i]) }", 0), ("for (i, _) in items.sorted() { use(items[i]) }", 0),
            ("for (i, _) in items.enumerated(1) { use(items[i]) }", 0), ("for (i, _) in .enumerated() { use(items[i]) }", 0),
            ("for (i, _) in .items.enumerated() { use(items[i]) }", 0), ("for (i, _) in .a.items.enumerated() { use(a.items[i]) }", 0),
            ("for (i, _) in make().enumerated() { use(make()[i]) }", 0), ("for (i, _) in items.enumerated() { use(items[]) }", 0),
        ])
        func `only the sequence that is counted, read by its own offset, is flagged`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`enumerated with subscript Tests`.findings(in: source).count == count)
        }
    }
#endif
