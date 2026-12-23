import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Package

    enum `Lint.Rule Tests` {}

    extension `Lint.Rule Tests` {
        @Suite
        struct `undeclared module import Tests` {
            @Suite struct Unit {}
        }
    }

    extension `Lint.Rule Tests`.`undeclared module import Tests`.Unit {
        @Test
        func `controls hold`() {
            for outcome in Lint.Rule.`undeclared module import`.outcomes() {
                #expect(outcome.holds, "\(outcome)")
            }
        }
    }

    extension `Lint.Rule Tests`.`undeclared module import Tests`.Unit {
        @Test
        func `reports an error by default`() {
            #expect(Lint.Rule.`undeclared module import`.severity.default == .error)
        }
    }
#endif
