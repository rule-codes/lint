import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Idiom

    @Suite struct `Lint.Rule.Idiom.Declarations Tests` {

        private static func count(_ rule: Lint.Rule, in source: Swift::String, file: Lint.Source.Name = "Sources/Test/Test.swift") -> Swift::Int {
            rule.observe(Lint.Source.parsed(from: source, file: file), .warning).findings.count
        }

        @Test(arguments: ["class Value", "enum Value", "actor Value", "extension Value", "extension [Int]"])
        func `a literal conformance beside a validating initializer is flagged in every kind of declaration`(declaration: Swift::String) {
            let source = "\(declaration): ExpressibleByStringLiteral { init(_ value: some StringProtocol) throws {} }"
            #expect(Self.count(.`literal conformance shadows validating init`, in: source) == 1)
        }
    }
#endif
