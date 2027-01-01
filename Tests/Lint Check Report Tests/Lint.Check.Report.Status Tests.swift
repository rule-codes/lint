#if Check
    import Lint_Check
    import Lint_Check_Report
    import Testing

    extension Lint.Check.Report.Status {
        @Suite struct Test {
            typealias Fixture = Lint.Check.Report.Fixture

            static func status(_ change: (inout Fixture) -> Swift.Void) -> Lint.Check.Report.Status {
                var fixture = Fixture()
                change(&fixture)
                return .init(fixture.report, expected: fixture.commitment)
            }

            @Test func `a complete report is clean, or has findings of a rule, a file or a control`() {
                #expect(Self.status { _ in } == .clean)
                #expect(
                    Self.status { $0.measurements = [Fixture.measurement(repairs: [Fixture.repair()], verdict: .findings([Fixture.finding()]))] }
                        == .findings
                )
                #expect(Self.status { $0.artifacts = [Fixture.evidence(.findings([Fixture.reason]), actual: "23")] } == .findings)
                #expect(
                    Self.status {
                        $0.controls[0] = Fixture.proof("long line", Fixture.length, .findings(2), actual: 1, .findings([Fixture.reason]))
                        $0.measurements = [Fixture.measurement(controls: $0.controls)]
                    } == .findings
                )
            }

            @Test func `an incomplete report is unmeasured, whatever it found`() {
                #expect(Self.status { $0.scope = .partial } == .unmeasured)
                #expect(Self.status { $0.artifacts = [Fixture.evidence(.findings([]), actual: "23")] } == .unmeasured)
            }

            @Test func `the exit codes are 0, 1 and 2`() {
                #expect([Lint.Check.Report.Status.clean, .findings, .unmeasured].map(\.code) == [0, 1, 2])
            }
        }
    }
#endif
