import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Definitions
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Idiom

    extension `Lint.Rule Tests` {
        @Suite
        struct `literal conformance shadows validating init Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension `Lint.Rule Tests`.`literal conformance shadows validating init Tests` {
        static func findings(in source: Swift::String) -> [Diagnostic.Record] {
            Lint.Rule.`literal conformance shadows validating init`
                .observe(Lint.Source.parsed(from: source, file: "Sources/Fixture/Value.swift"), .warning)
                .findings
        }
    }

    extension `Lint.Rule Tests`.`literal conformance shadows validating init Tests`.Unit {
        @Test
        func `literal conformance alongside a throwing string protocol initializer is flagged`() {
            let findings = `Lint.Rule Tests`.`literal conformance shadows validating init Tests`.findings(
                in: """
                    struct Value: ExpressibleByStringLiteral {
                        init(_ value: some StringProtocol) throws {}
                    }
                    """
            )
            #expect(findings.count == 1)
            #expect(findings.first?.severity == .warning)
            #expect(findings.first?.message == Guidance.Rule<Lint.Place>.`literal conformance shadows validating init`.message())
        }

        @Test
        func `each half of the predicate alone is lawful`() {
            let findings = `Lint.Rule Tests`.`literal conformance shadows validating init Tests`.findings(
                in: """
                    struct Validated {
                        init(_ value: some StringProtocol) throws {}
                    }
                    struct Literal: ExpressibleByStringLiteral {
                        init(_ value: some StringProtocol) {}
                    }
                    """
            )
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`literal conformance shadows validating init Tests`.`Edge Case` {
        @Test
        func `qualified conformance and typed initializer in separate extensions still fire`() {
            let findings = `Lint.Rule Tests`.`literal conformance shadows validating init Tests`.findings(
                in: """
                    struct Value {}
                    extension Value: Swift.ExpressibleByStringLiteral {}
                    extension Value {
                        init(_ value: some Swift.StringProtocol) throws(Value.Error) {}
                    }
                    """
            )
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`literal conformance shadows validating init Tests`.`Edge Case` {
        @Test(arguments: [
            ("extension A.B: ExpressibleByStringLiteral {}\nextension A.B { init(_ value: some StringProtocol) throws {} }", 1),
            ("extension A.B: ExpressibleByStringLiteral {}\nextension A.C { init(_ value: some StringProtocol) throws {} }", 0),
            ("extension A { struct B: ExpressibleByStringLiteral {} }\nextension A.B { init(_ value: some StringProtocol) throws {} }", 1),
            ("struct A: ~Copyable, ExpressibleByStringLiteral { init(_ value: some StringProtocol) throws {} }", 1),
            ("struct A: ~Copyable { init(_ value: some StringProtocol) throws {} }", 0),
            ("extension [Int].B: ExpressibleByStringLiteral {}\nextension B { init(_ value: some StringProtocol) throws {} }", 0),
        ])
        func `the two halves meet by the full name of their type`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`literal conformance shadows validating init Tests`.findings(in: source).count == count)
        }
    }
#endif
