#if Check
    internal import Cardinal
    internal import File_System
    public import Git
    public import Lint
    internal import Lint_Engine
    public import Lint_Place
    import Path

    extension Lint.Check.Measurement {
        public static func linter(
            engine: Lint.Check.Engine.ID,
            subject: Lint.Check.Subject,
            rules: [Lint.Check.Rule.ID],
            generated: Swift.Set<Git.Path> = [],
            outcome measured: Lint.Run.Outcome
        ) -> Self {
            let outcome = Self.unreadable(measured)
            let linted = subject.linted(generated: generated).map(\.description)
            guard !linted.isEmpty else {
                return .init(
                    engine: engine,
                    subject: subject,
                    rules: .init(active: rules, applicable: []),
                    files: linted,
                    verdict: .unmeasured([.init(code: "zero-files", detail: "no source files")])
                )
            }
            guard !rules.isEmpty else {
                return .init(
                    engine: engine,
                    subject: subject,
                    rules: .init(active: rules, applicable: []),
                    files: linted,
                    verdict: .unmeasured([.init(code: "zero-rules", detail: "no active rules")])
                )
            }

            let files = outcome.files.map(\.string)
            var unmeasured: [Lint.Check.Reason] = []
            let rootPrefix = subject.root.hasSuffix("/") ? subject.root : subject.root + "/"
            let expectedFiles = Swift.Set(linted.map { rootPrefix + $0 })
            if Swift.Set(files) != expectedFiles {
                unmeasured.append(
                    .init(
                        code: "file-mismatch",
                        detail: "linter measured \(files.count) files, expected \(expectedFiles.count)"
                    )
                )
            }
            let observations: [Lint.Check.Rule.Observation] = outcome.observations.map { obs in
                let coverage: Lint.Check.Rule.Coverage
                switch obs.coverage {
                case .measured:
                    coverage = .measured

                case .unmeasured(let reason):
                    let mapped = mapReason(reason)
                    coverage = .unmeasured(mapped)
                    unmeasured.append(mapped)
                }
                return .init(
                    file: obs.file.string,
                    rule: .init(engine: engine, token: obs.rule.underlying),
                    applicable: obs.applicability.isApplicable,
                    coverage: coverage
                )
            }

            let repairs: [Lint.Check.Repair.Evidence] = outcome.repairs.map { proposal in
                let disposition: Lint.Check.Repair.Evidence.Disposition
                switch proposal.proposal {
                case .edits(let edits):
                    disposition = .edits(
                        edits.map { edit in
                            switch edit {
                            case .rewrite(let path, let contents):
                                .rewrite(path: path.portable, contents: contents)

                            case .create(let path, let contents):
                                .create(path: path.portable, contents: contents)

                            case .move(let from, let to):
                                .move(from: from.portable, to: to.portable)

                            case .delete(let path):
                                .delete(path: path.portable)
                            }
                        }
                    )

                case .unchanged:
                    disposition = .unchanged

                case .refused(let reason):
                    disposition = .refused(mapReason(reason))
                }
                return .init(
                    file: proposal.file.string,
                    rule: .init(engine: engine, token: proposal.rule.underlying),
                    disposition: disposition
                )
            }

            let capabilities = Swift.Dictionary(
                repairs.map { ($0.id, Self.capability(of: $0)) },
                uniquingKeysWith: { _, _ in
                    .unavailable(.init(code: "ambiguous-repair", detail: "more than one repair proposed"))
                }
            )

            func mapFinding(_ finding: Lint.Finding) -> Lint.Check.Finding {
                let record = finding.record
                let rule = Lint.Check.Rule.ID(engine: engine, token: record.identifier)
                let file = record.location.file.path?.string ?? record.location.file.id
                return .init(
                    rule: rule,
                    diagnostic: record,
                    repair: capabilities[.init(file: file, rule: rule)]
                        ?? .unavailable(.init(code: "repair-unavailable", detail: "repair unavailable"))
                )
            }

            let findings = outcome.findings.map(mapFinding)
            let suppressions = outcome.suppressed.map(mapFinding)

            let controls: [Lint.Check.Rule.Control.Evidence] = outcome.controls.map { control in
                let verdict: Lint.Check.Artifact.Verdict
                switch control.coverage {
                case .measured:
                    let expected = control.expectation.count
                    verdict =
                        Swift.Int(clamping: control.actualFindings) == expected
                        ? .clean
                        : .findings([
                            .init(
                                code: "control-count",
                                detail: "expected \(expected), received \(control.actualFindings)"
                            )
                        ])

                case .unmeasured(let reason):
                    verdict = .unmeasured([mapReason(reason)])
                }
                return .init(
                    identity: control.identity.underlying,
                    rule: .init(engine: engine, token: control.rule.underlying),
                    expectation: control.expectation,
                    actualFindings: Swift.Int(clamping: control.actualFindings),
                    verdict: verdict
                )
            }

            let verdict: Lint.Check.Measurement.Verdict =
                if !unmeasured.isEmpty {
                    .unmeasured(unmeasured)
                } else if findings.isEmpty {
                    .clean
                } else {
                    .findings(findings)
                }

            return Lint.Check.Measurement(
                engine: engine,
                subject: subject,
                rules: .init(active: rules, applicable: outcome.applicable.map { .init(engine: engine, token: $0.underlying) }),
                files: files,
                observations: observations,
                suppressions: suppressions,
                repairs: repairs,
                controls: controls,
                verdict: verdict
            )
        }

        public static func unreadable(_ outcome: Lint.Run.Outcome) -> Lint.Run.Outcome {
            var findings = outcome.findings
            var repairs = outcome.repairs
            var proposed = Swift.Dictionary(grouping: repairs, by: \.file).mapValues { Swift.Set($0.map(\.rule)) }
            let observations = outcome.observations.map { observation -> Lint.Run.Observation in
                guard case .unmeasured(.unsupportedSourceShape(let detail)) = observation.coverage else {
                    return observation
                }
                let file = observation.file.string
                findings.append(
                    Lint.Finding(
                        record: Diagnostic.Record(
                            location: Source.Location(
                                fileID: file,
                                filePath: observation.file,
                                line: Text.Line.Number(1),
                                column: Text.Line.Column(_unchecked: Cardinal.one)
                            ),
                            severity: .error,
                            identifier: observation.rule.underlying,
                            message: "[\(observation.rule.underlying)]: the rule cannot read this file: \(detail). "
                                + "Write the file in a shape the rule reads, or teach the rule this shape."
                        )
                    )
                )
                if proposed[observation.file, default: []].insert(observation.rule).inserted {
                    repairs.append(
                        .init(
                            file: observation.file,
                            rule: observation.rule,
                            proposal: .refused(.unsupportedSourceShape(detail))
                        )
                    )
                }
                return .init(
                    file: observation.file,
                    rule: observation.rule,
                    coverage: .measured,
                    applicability: .applicable
                )
            }
            return .init(
                findings: findings,
                suppressed: outcome.suppressed,
                files: outcome.files,
                rules: outcome.rules,
                observations: observations,
                repairs: repairs,
                controls: outcome.controls
            )
        }

        private static func capability(of evidence: Lint.Check.Repair.Evidence) -> Lint.Check.Repair.Capability {
            switch evidence.disposition {
            case .edits: .automatic
            case .refused(let reason): .unavailable(reason)
            case .unchanged: .unavailable(.init(code: "unchanged", detail: "no edits proposed"))
            }
        }

        private static func mapReason(_ reason: Lint.Rule.Reason) -> Lint.Check.Reason {
            switch reason {
            case .missingSemanticContext:
                .init(code: "missing-semantic-context", detail: "missing semantic context")

            case .unsupportedSourceShape(let detail):
                .init(code: "unsupported-source-shape", detail: detail)

            case .repairUnavailable:
                .init(code: "repair-unavailable", detail: "repair unavailable")

            case .ambiguousRepair(let detail):
                .init(code: "ambiguous-repair", detail: detail)

            case .other(let code, let detail):
                .init(code: code, detail: detail)
            }
        }
    }
#endif
