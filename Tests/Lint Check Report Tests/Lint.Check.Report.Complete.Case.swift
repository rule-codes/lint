#if Check
    import Lint_Check
    import Lint_Check_Report
    import Testing

    extension Lint.Check.Report.Complete {
        struct Case: Sendable {
            let name: Swift.String
            let error: Lint.Check.Report.Complete.Error?
            let change: @Sendable (inout Lint.Check.Report.Fixture) -> Swift.Void

            init(_ name: Swift.String, _ error: Lint.Check.Report.Complete.Error?, _ change: @escaping @Sendable (inout Lint.Check.Report.Fixture) -> Swift.Void) {
                self.name = name
                self.error = error
                self.change = change
            }
        }
    }

    extension Lint.Check.Report.Complete.Case: Testing.CustomTestStringConvertible {
        var testDescription: Swift.String { name }

        var fault: Lint.Check.Report.Complete.Error? {
            var fixture = Lint.Check.Report.Fixture()
            change(&fixture)
            return fixture.fault
        }
    }
#endif
