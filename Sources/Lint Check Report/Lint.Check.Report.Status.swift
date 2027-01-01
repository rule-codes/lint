#if Check
    extension Lint.Check.Report {
        public enum Status: Swift.Int32, Sendable {
            case clean = 0
            case findings = 1
            case unmeasured = 2

            public init(
                _ report: Lint.Check.Report,
                expected commitment: Lint.Check.Report.Commitment
            ) {
                do { _ = try Lint.Check.Report.Complete(report, expected: commitment) } catch {
                    self = .unmeasured
                    return
                }
                let engineFindings = report.measurements.contains { measurement in
                    if case .findings = measurement.verdict { true } else { false }
                }
                let artifactFindings = report.artifacts.contains { evidence in
                    if case .findings = evidence.verdict { true } else { false }
                }
                let controlFindings = report.controls.contains { evidence in
                    if case .findings = evidence.verdict { true } else { false }
                }
                self = engineFindings || artifactFindings || controlFindings ? .findings : .clean
            }
        }
    }

    extension Lint.Check.Report.Status {

        public var code: Swift.Int32 { rawValue }
    }
#endif
