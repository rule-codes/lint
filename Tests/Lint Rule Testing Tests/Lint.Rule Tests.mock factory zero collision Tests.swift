import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Testing

    enum `Lint.Rule Tests` {}

    extension `Lint.Rule Tests` {
        @Suite
        struct `mock factory zero collision Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`mock factory zero collision Tests` {

        static func findings(
            in source: String,
            file: Lint.Source.Name = "/Tests/X/Test.swift"
        ) -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: file)
            return Lint.Rule.`mock factory zero collision`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`mock factory zero collision Tests`.Unit {
        @Test
        func `unsafeBitCast with bare tag is flagged`() {
            let source = """
                let value = unsafeBitCast(tag, to: UnownedJob.self)
                """
            let findings = `Lint.Rule Tests`.`mock factory zero collision Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `unsafeBitCast with tag offset is permitted`() {
            let source = """
                let value = unsafeBitCast(tag &+ 1, to: UnownedJob.self)
                """
            let findings = `Lint.Rule Tests`.`mock factory zero collision Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `unsafeBitCast with regular plus offset is permitted`() {
            let source = """
                let value = unsafeBitCast(tag + 1, to: UnownedJob.self)
                """
            let findings = `Lint.Rule Tests`.`mock factory zero collision Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `unrelated function call is not flagged`() {
            let source = """
                let value = makeValue(tag, to: UnownedJob.self)
                """
            let findings = `Lint.Rule Tests`.`mock factory zero collision Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `mock factory body with bare tag is flagged`() {
            let source = """
                extension UnownedJob {
                    public static func mock(_ tag: Int = 0) -> UnownedJob {
                        unsafeBitCast(tag, to: UnownedJob.self)
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`mock factory zero collision Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`mock factory zero collision Tests`.`Edge Case` {
        @Test(arguments: [
            ("mock.unsafeBitCast(tag, to: Job.self)", 0), ("unsafeBitCast()", 0), ("unsafeBitCast(tag as Int, to: Job.self)", 0),
            ("unsafeBitCast(job.tag, to: Job.self)", 0), ("unsafeBitCast(self, to: Job.self)", 0), ("unsafeBitCast(tag, to: UInt.self)", 0),
            ("unsafeBitCast(tag, to: type)", 1), ("unsafeBitCast(tag, Job.self)", 1),
        ])
        func `only a bare tag cast to something else than an integer is flagged`(call: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`mock factory zero collision Tests`.findings(in: "let value = \(call)").count == count)
        }
    }
#endif
