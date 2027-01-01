#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Idiom

    extension `Lint.Rule Tests` {
        @Suite
        struct `fatal error outside tests Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`fatal error outside tests Tests` {
        static func findings(
            _ source: Swift::String,
            file: Swift::String = "Sources/Fixture/Fixture.swift"
        ) -> [Diagnostic.Record] {
            Lint.Rule.`fatal error outside tests`
                .observe(Lint.Source.parsed(from: source, file: Lint.Source.Name(file)), .warning)
                .findings
        }
    }

    extension `Lint.Rule Tests`.`fatal error outside tests Tests`.Unit {
        @Test
        func `fatal error in sources is flagged`() {
            let findings = `Lint.Rule Tests`.`fatal error outside tests Tests`.findings(
                "func f() { fatalError(\"unreachable\") }"
            )
            #expect(findings.count == 1)
            #expect(findings[0].message.hasPrefix("[fatal error outside tests] [SOURCE-FATAL-ERROR]:"))
        }

        @Test
        func `module-qualified fatal error is flagged`() {
            let findings = `Lint.Rule Tests`.`fatal error outside tests Tests`.findings(
                "func f() { Swift.fatalError() }"
            )
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`fatal error outside tests Tests`.`Edge Case` {
        @Test
        func `fatal error in tests is admitted`() {
            let findings = `Lint.Rule Tests`.`fatal error outside tests Tests`.findings(
                "func f() { fatalError() }",
                file: "Tests/Fixture Tests/Fixture Tests.swift"
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `a member named fatalError is not the trap`() {
            let findings = `Lint.Rule Tests`.`fatal error outside tests Tests`.findings(
                "func f() { logger.fatalError(\"message\") }"
            )
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`fatal error outside tests Tests`.Integration {
        @Test
        func `fatal error in an absolute source path is flagged`() {
            let findings = `Lint.Rule Tests`.`fatal error outside tests Tests`.findings(
                "func f() { fatalError() }",
                file: "/workspace/swift-fixture/Sources/Fixture/Fixture.swift"
            )
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests` {
        @Suite struct `fatal error outside tests Never body Tests` {
            static func count(_ source: Swift::String) -> Swift::Int {
                `Lint.Rule Tests`.`fatal error outside tests Tests`.findings(source).count
            }
        }
    }

    extension `Lint.Rule Tests`.`fatal error outside tests Never body Tests` {
        @Test func `the only statement of a function returning Never is skipped`() {
            #expect(Self.count("func f() -> Never { fatalError(\"unreachable\") }") == 0)
        }

        @Test func `a returned fatal error in a function returning Swift Never is skipped`() {
            #expect(Self.count("func f() -> Swift.Never { return Swift.fatalError() }") == 0)
        }

        @Test func `the only statement of a method returning Never is skipped`() {
            #expect(Self.count("struct S { static func trap(_ message: String) -> Never { fatalError(message) } }") == 0)
        }

        @Test func `the only statement of a computed property of type Never is skipped`() {
            #expect(Self.count("struct Leaf: Rendering { var body: Never { fatalError() } }") == 0)
        }

        @Test func `the only statement of a borrowing getter of type Never is skipped`() {
            #expect(Self.count("struct Leaf { var body: Never { borrowing get { return fatalError(\"leaf\") } } }") == 0)
        }

        @Test func `the only statement of a subscript of type Never is skipped`() {
            #expect(Self.count("struct S { subscript(index: Int) -> Never { fatalError() } }") == 0)
        }

        @Test func `the only statement of a subscript getter of type Never is skipped`() {
            #expect(Self.count("struct S { subscript(index: Int) -> Never { get { fatalError() } } }") == 0)
        }

        @Test func `a function returning Never that does other work first is counted`() {
            #expect(Self.count("func f() -> Never { log(); fatalError() }") == 1)
        }

        @Test func `a property of type Never that does other work first is counted`() {
            #expect(Self.count("struct Leaf { var body: Never { log(); fatalError() } }") == 1)
        }

        @Test func `a fatal error under a branch of a function returning Never is counted`() {
            #expect(Self.count("func f(_ c: Bool) -> Never { if c { fatalError(\"a\") } else { fatalError(\"b\") } }") == 2)
        }

        @Test func `a fatal error in a closure inside a function returning Never is counted`() {
            #expect(Self.count("func f() -> Never { run { fatalError() } }") == 1)
        }

        @Test func `the only statement of a function returning something else is counted`() {
            #expect(Self.count("func f() -> Int { fatalError() }") == 1)
        }

        @Test func `the only statement of a function returning optional Never is counted`() {
            #expect(Self.count("func f() -> Never? { fatalError() }") == 1)
        }

        @Test func `the only statement of a function without a return type is counted`() {
            #expect(Self.count("func f() { fatalError() }") == 1)
        }

        @Test func `the only statement of a property of another type is counted`() {
            #expect(Self.count("struct Leaf { var body: Int { fatalError() } }") == 1)
        }

        @Test func `the only statement of a closure of type Never is counted`() {
            #expect(Self.count("let trap: () -> Never = { fatalError() }") == 1)
        }

        @Test func `the only statement of a setter of a Never property is counted`() {
            #expect(Self.count("struct S { var x: Never { get { fatalError() } set { fatalError() } } }") == 1)
        }
    }

    extension `Lint.Rule Tests`.`fatal error outside tests Tests`.`Edge Case` {
        @Test(arguments: [
            ("@available(*, unavailable) func f() { fatalError() }", 0),
            ("@available(*, unavailable) struct S { func f() { fatalError() } }", 0),
            ("@available(macOS 27, *) func f() { fatalError() }", 1),
            ("@inlinable func f() { fatalError() }", 1),
            ("@objc(unavailable) func f() { fatalError() }", 1),
            ("@available(*, deprecated) @available(*, unavailable) func f() { fatalError() }", 0),
            ("#if DEBUG\nfunc f() { fatalError() }\n#endif", 1),
        ])
        func `a trap in a declaration that nobody can call is admitted`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`fatal error outside tests Tests`.findings(source).count == count)
        }

        @Test(arguments: [
            ("Sources/A Test Support/A.swift", 0), ("/w/p/Sources/A Test Support/A.swift", 0), ("Sources/A Test Support Kit/A.swift", 1), ("Scripts/A.swift", 0),
        ])
        func `test support and code outside Sources are not read`(file: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`fatal error outside tests Tests`.findings("func f() { fatalError() }", file: file).count == count)
        }

        @Test(arguments: [
            ("func f() -> Swift::Never { fatalError() }", 0), ("func f() -> Other::Never { fatalError() }", 1),
            ("func f() -> Other.Never { fatalError() }", 1), ("func f() -> [Never] { fatalError() }", 1), ("func f() -> Swift.Int { fatalError() }", 1),
            ("struct S { var a = { fatalError() }() }", 1), ("struct S { init() { fatalError() } }", 1), ("struct S { var a: Never { set { fatalError() } } }", 1),
            ("struct S { subscript(i: Int) -> Int { fatalError() } }", 1), ("make().fatalError()", 0), ("run(fatalError())", 1),
            ("struct S { var a { fatalError() } }", 1), ("handlers[0]()", 0),
        ])
        func `only a body whose own type is the standard Never may trap`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`fatal error outside tests Tests`.findings(source).count == count)
        }
    }
#endif
