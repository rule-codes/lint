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
        struct `standard sequence forEach Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension `Lint.Rule Tests`.`standard sequence forEach Tests` {
        static func findings(in source: String) -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: "test.swift")
            return Lint.Rule.`standard sequence forEach`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`standard sequence forEach Tests`.Unit {
        @Test
        func `a forEach over a range is reported and becomes a for loop`() {
            let text = """
                func f(count: Int) {
                    (0..<count).forEach { index in
                        print(index)
                    }
                }

                """
            #expect(`Lint.Rule Tests`.`standard sequence forEach Tests`.findings(in: text).count == 1)
            #expect(
                Idiom.ForEach.rewritten(text) == """
                    func f(count: Int) {
                        for index in 0..<count {
                            print(index)
                        }
                    }

                    """
            )
        }

        @Test
        func `the closure argument takes a name the closure does not use, and a return of the closure becomes continue`() {
            let text = """
                func f() {
                    [a, b, c].filter { $0 > 1 }.forEach {
                        guard $0 != 2 else { return }
                        print($0, [1].map { $0 + 1 })
                    }
                }

                """
            #expect(
                Idiom.ForEach.rewritten(text) == """
                    func f() {
                        for element in ([a, b, c].filter { $0 > 1 }) {
                            guard element != 2 else { continue }
                            print(element, [1].map { $0 + 1 })
                        }
                    }

                    """
            )
        }

        @Test
        func `two parameters of zip become a tuple pattern`() {
            let text = """
                func f(keys: [Int], values: [Int]) {
                    zip(keys, values).forEach { (key, value) in check(key, value) }
                }

                """
            #expect(
                Idiom.ForEach.rewritten(text) == """
                    func f(keys: [Int], values: [Int]) {
                        for (key, value) in zip(keys, values) { check(key, value) }
                    }

                    """
            )
        }

        @Test
        func `a try before an array literal goes, since only the closure can throw`() {
            let text = """
                func f() throws {
                    try [a, b].forEach { try check($0) }
                }

                """
            #expect(
                Idiom.ForEach.rewritten(text) == """
                    func f() throws {
                        for element in [a, b] { try check(element) }
                    }

                    """
            )
        }

        @Test
        func `enumerated of any receiver is a standard sequence`() {
            let text = "func f(v: [Int]) { v.enumerated().forEach { offset, value in print(offset, value) } }\n"
            #expect(
                Idiom.ForEach.rewritten(text)
                    == "func f(v: [Int]) { for (offset, value) in v.enumerated() { print(offset, value) } }\n"
            )
        }
    }

    extension `Lint.Rule Tests`.`standard sequence forEach Tests`.`Edge Case` {
        @Test
        func `a forEach whose receiver the syntax does not show to be standard is neither reported nor rewritten`() {
            let unknown = [
                "func f(header: Header) { header.bitmap.ones.forEach { bitIndex in use(bitIndex) } }\n",
                "func f(v: [Int]) { v.forEach { print($0) } }\n",
                "func f(v: [Int]) { v.reversed().forEach { print($0) } }\n",
                "func f(buffer: Buffer) { buffer.initialization.forEach { use($0) } }\n",
            ]
            for text in unknown {
                #expect(`Lint.Rule Tests`.`standard sequence forEach Tests`.findings(in: text).isEmpty, "\(text)")
                #expect(Idiom.ForEach.rewritten(text) == nil, "\(text)")
            }
        }

        @Test
        func `a forEach the rewrite could change in meaning is left as it is`() {
            let refused = [
                "func f() { (0..<3).forEach { [weak self] x in print(x) } }\n",
                "func f() { (0..<3).forEach { (x: Int) in print(x) } }\n",
                "func f(v: [Int]) { (0..<3).forEach { x in for y in v { if y == x { return } } } }\n",
                "func f() { (0..<3).forEach { x in return print(x) } }\n",
                "func f() { [1: 2].forEach { print($0, $1) } }\n",
                "func f() { let x: Void = (0..<3).forEach { print($0) } }\n",
                "func f() { (0..<3).forEach(print) }\n",
                "func f() {\n    // swift-format-ignore: ReplaceForEachWithForLoop\n    (0..<3).forEach { print($0) }\n}\n",
                "// swift-format-ignore-file\nfunc f() { (0..<3).forEach { print($0) } }\n",
            ]
            for text in refused {
                #expect(Idiom.ForEach.rewritten(text) == nil, "\(text)")
            }
        }

        @Test
        func `nested forEach statements over standard sequences both become loops, and comments stay`() {
            let text = """
                func f(rows: Int, columns: Int) {
                    // Each cell.
                    (0..<rows).forEach { row in
                        (0..<columns).forEach { column in
                            if column == 0 { return }
                            print(row, column)
                        }
                    } // done
                }

                """
            #expect(
                Idiom.ForEach.rewritten(text) == """
                    func f(rows: Int, columns: Int) {
                        // Each cell.
                        for row in 0..<rows {
                            for column in 0..<columns {
                                if column == 0 { continue }
                                print(row, column)
                            }
                        } // done
                    }

                    """
            )
        }
    }

    extension `Lint.Rule Tests`.`standard sequence forEach Tests`.`Edge Case` {
        @Test
        func `a forEach over literals the closure types is reported and not rewritten`() {
            let range = "func f() { (0..<4).forEach { takesUInt8($0) } }\n"
            let colors = "func f() { [.red, .blue].forEach { paint($0) } }\n"
            let strides = "func f() { stride(from: 0, to: 8, by: 2).enumerated().forEach { use($0) } }\n"
            for text in [range, colors, strides] {
                #expect(`Lint.Rule Tests`.`standard sequence forEach Tests`.findings(in: text).count == 1)
                #expect(Idiom.ForEach.rewritten(text) == nil)
            }
            #expect(Idiom.ForEach.rewritten("func f(n: Int) { (0..<n).forEach { use($0) } }\n") != nil)
        }
    }

    extension `Lint.Rule Tests`.`standard sequence forEach Tests`.`Edge Case` {
        @Test(arguments: [
            "(0..<n)", "(0...n)", "[a, b]", "[a: b]", "\"text\"", "([a, b])", "zip(a, b)", "stride(from: a, to: b, by: c)", "x.enumerated()",
            "[a].map { $0 }", "[a].reversed()", "[a: b].keys", "[a: b].values", "[a].lazy", "([a].indices)", "[a].lazy.filter { $0 }.dropFirst()",
        ])
        func `a receiver the syntax shows to be of the standard library is reported`(receiver: String) {
            #expect(`Lint.Rule Tests`.`standard sequence forEach Tests`.findings(in: "func f() { \(receiver).forEach { use($0) } }").count == 1)
        }

        @Test(arguments: [
            "(a + b)", "(a..<b, c)", "(range: a..<b)", "(a < b ? c : d)", "make()", "v.map { $0 }", "[a].custom()", "[a].count", "v.keys", ".all", "self", "v[0]", "[a]?",
            "(a ..< b + 1)", "makers[0]()", ".make()",
        ])
        func `a receiver that may be anything is not reported`(receiver: String) {
            #expect(`Lint.Rule Tests`.`standard sequence forEach Tests`.findings(in: "func f() { \(receiver).forEach { use($0) } }").isEmpty)
        }

        @Test(arguments: [
            "[1, 2]", "[1.5]", "[true]", "[nil]", "[\"a\"]", "[-1]", "[.a(1)]", "[(1, .b)]", "[[1]]", "[[1: 2]]", "[[:]]", "[1: a]", "[a: 1]", "[:]", "([1])",
            "(1...2)", "zip([1], a)", "stride(from: 1, to: 2, by: 1)", "[1].reversed()", "[1: 2].keys", "[1].map { $0 }",
        ])
        func `a receiver of literals alone is reported and keeps its closure, which gives them their type`(receiver: String) {
            let text = "func f() { \(receiver).forEach { use($0) } }\n"
            #expect(`Lint.Rule Tests`.`standard sequence forEach Tests`.findings(in: text).count == 1)
            #expect(Idiom.ForEach.rewritten(text) == nil)
        }

        @Test(arguments: [
            ("[1, a]", "[1, a]"), ("[a: b]", "[a: b]"), ("[[a]]", "[[a]]"), ("[[a: 1]]", "[[a: 1]]"), ("[(1, a)]", "[(1, a)]"), ("[a.b]", "[a.b]"), ("[a.b()]", "[a.b()]"),
            ("[-a]", "[-a]"), ("[f(1)]", "[f(1)]"), ("(1...a)", "1...a"), ("(a...1)", "a...1"), ("zip(a, b)", "zip(a, b)"), ("zip(.make(), a)", "zip(.make(), a)"),
            ("stride(from: a, to: 2, by: 1)", "stride(from: a, to: 2, by: 1)"),
            ("[a].lazy", "[a].lazy"), ("f(1).enumerated()", "f(1).enumerated()"), ("v[0].enumerated()", "v[0].enumerated()"),
        ])
        func `a receiver with one value of a known type becomes a loop`(receiver: String, sequence: String) {
            #expect(Idiom.ForEach.rewritten("func f() { \(receiver).forEach { use($0) } }\n") == "func f() { for element in \(sequence) { use(element) } }\n")
        }

        @Test(arguments: [
            "(0..<n).forEach(1) { use($0) }", "(0..<n).forEach() { use($0) }", "(0..<n).forEach { use($0) } then: { }", "(0..<n).forEach(_:) { use($0) }",
            "(0..<n).map { use($0) }", "forEach { use($0) }", "try? (0..<n).forEach { use($0) }", "try! (0..<n).forEach { use($0) }", "[a?.b].forEach { use($0) }",
            "try [g()].forEach { use($0) }", "try [v[0]].forEach { use($0) }", "(0..<n).forEach { @MainActor x in use(x) }", "(0..<n).forEach { x throws in use(x) }",
            "(0..<n).forEach { x -> Void in use(x) }", "(0..<n).forEach { () in use() }", "(0..<n).forEach { (x y) in use(y) }", "(0..<n).forEach { (x...) in use(x) }",
            "(0..<n).forEach { x in use($0) }", "(0..<n).forEach { x in use($1) }", "zip(a, b).forEach { use($2) }", "(0..<n).forEach { use($0, element, item, value) }",
            "(0..<n).forEach { while a { return } }", "(0..<n).forEach { repeat { return } while a }", "/* swift-format-ignore */ (0..<n).forEach { use($0) }",
            "await (0..<n).forEach { use($0) }",
        ])
        func `a call that is no plain loop, or whose loop could mean something else, is left as it is`(statement: String) {
            let text = "func f() {\n    \(statement)\n}\n"
            #expect(`Lint.Rule Tests`.`standard sequence forEach Tests`.findings(in: text).isEmpty)
            #expect(Idiom.ForEach.rewritten(text) == nil)
        }

        @Test(arguments: [
            ("(0..<n).forEach { _ in use() }", "for _ in 0..<n { use() }"),
            ("(0..<n).forEach { use() }", "for _ in 0..<n { use() }"),
            ("(0..<n).forEach { (x) in use(x) }", "for x in 0..<n { use(x) }"),
            ("(0..<n).forEach { use($0, element) }", "for item in 0..<n { use(item, element) }"),
            ("(0..<n).forEach { use($0, element, item) }", "for value in 0..<n { use(value, element, item) }"),
            ("(0..<n).forEach { x in run { return x } }", "for x in 0..<n { run { return x } }"),
            ("(0..<n).forEach { x in func g() { return } }", "for x in 0..<n { func g() { return } }"),
            ("(0..<n).forEach { x in var a: Int { return x } }", "for x in 0..<n { var a: Int { return x } }"),
            ("(0..<n).forEach { x in if x == 1 { return } }", "for x in 0..<n { if x == 1 { continue } }"),
            ("(0..<n).forEach { run { use($0) } }", "for _ in 0..<n { run { use($0) } }"),
            ("(0..<n).forEach { x in use(x) } // all", "for x in 0..<n { use(x) } // all"),
            ("(0..<n).forEach { x in // each\n        use(x)\n    }", "for x in 0..<n { // each\n        use(x)\n    }"),
            ("/* a */ (0..<n).forEach { x in use(x) }", "/* a */ for x in 0..<n { use(x) }"),
            ("/* a */ try (0..<n).forEach { x in try use(x) }", "/* a */ for x in 0..<n { try use(x) }"),
            ("[a].map({ $0 }).forEach { x in use(x) }", "for x in ([a].map({ $0 })) { use(x) }"),
        ])
        func `a closure becomes the body of a loop that does the same`(statement: String, loop: String) {
            #expect(Idiom.ForEach.rewritten("func f() {\n    \(statement)\n}\n") == "func f() {\n    \(loop)\n}\n")
        }

        @Test
        func `the rule's repair rewrites the file, and leaves one it cannot read or change`() {
            func proposal(_ text: String) -> Lint.Rule.Repair.Proposal {
                Lint.Rule.`standard sequence forEach`.repair(Lint.Source.parsed(from: text, file: "Sources/A/A.swift"))
            }
            guard case .edits(let edits) = proposal("(0..<n).forEach { use($0) }\n") else {
                Issue.record("expected an edit")
                return
            }
            #expect(edits.count == 1)
            #expect("\(edits)".contains("for element in 0..<n"))
            for text in ["use(1)\n", "func f( { (0..<n).forEach { use($0) } }\n"] {
                guard case .unchanged = proposal(text) else {
                    Issue.record("expected no edit of \(text)")
                    continue
                }
            }
        }
    }
#endif
