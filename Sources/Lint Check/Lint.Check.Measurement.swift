#if Check
    public import JSON

    extension Lint.Check {
        public struct Measurement: Sendable {
            public let engine: Engine.ID
            public let subject: Subject
            public let rules: Rules
            public let files: [Swift.String]
            public let observations: [Lint.Check.Rule.Observation]
            public let suppressions: [Finding]
            public let repairs: [Repair.Evidence]
            public let controls: [Lint.Check.Rule.Control.Evidence]
            public let verdict: Verdict

            public init(
                engine: Engine.ID,
                subject: Subject,
                rules: Rules,
                files: [Swift.String],
                observations: [Lint.Check.Rule.Observation] = [],
                suppressions: [Finding] = [],
                repairs: [Repair.Evidence] = [],
                controls: [Lint.Check.Rule.Control.Evidence] = [],
                verdict: Verdict
            ) {
                self.engine = engine
                self.subject = subject
                self.rules = rules
                self.files = files.sorted()
                self.observations = observations.sorted {
                    ($0.file, $0.rule.token) < ($1.file, $1.rule.token)
                }
                self.suppressions = suppressions.sorted {
                    ($0.diagnostic.location.file.id, $0.diagnostic.location.line, $0.rule.token)
                        < ($1.diagnostic.location.file.id, $1.diagnostic.location.line, $1.rule.token)
                }
                self.repairs = repairs.sorted {
                    ($0.file, $0.rule.token) < ($1.file, $1.rule.token)
                }
                self.controls = controls.sorted {
                    ($0.rule.engine.token, $0.rule.token, $0.identity)
                        < ($1.rule.engine.token, $1.rule.token, $1.identity)
                }
                self.verdict = verdict
            }
        }
    }

    extension Lint.Check.Measurement {
        public func demoting(
            findingsWhere predicate: (Lint.Check.Finding) -> Swift.Bool
        ) -> Self {
            guard case .findings(let findings) = verdict else { return self }
            return .init(
                engine: engine,
                subject: subject,
                rules: rules,
                files: files,
                observations: observations,
                suppressions: suppressions,
                repairs: repairs,
                controls: controls,
                verdict: .findings(
                    findings.map { $0.diagnostic.severity == .error && predicate($0) ? $0.demoted : $0 }
                )
            )
        }
    }

    extension Lint.Check.Measurement {
        public func suppressing(
            findingsWhere predicate: (Lint.Check.Finding) -> Swift.Bool
        ) -> Self {
            guard case .findings(let findings) = verdict else { return self }
            let suppressed = findings.filter(predicate)
            guard !suppressed.isEmpty else { return self }
            let kept = findings.filter { !predicate($0) }
            return .init(
                engine: engine,
                subject: subject,
                rules: rules,
                files: files,
                observations: observations,
                suppressions: suppressions + suppressed,
                repairs: repairs,
                controls: controls,
                verdict: kept.isEmpty ? .clean : .findings(kept)
            )
        }
    }

    extension Lint.Check.Measurement: JSON.Coded {
        public static var coder: Coder { Coder() }
    }
#endif
