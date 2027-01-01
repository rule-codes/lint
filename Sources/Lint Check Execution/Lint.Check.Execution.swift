#if Check
    import Git
    extension Lint.Check {
        public struct Execution: Sendable {
            private let drivers: [Engine.ID: Engine.Driver]

            public init(drivers: [Engine.Driver]) throws(Error) {
                var registered: [Engine.ID: Engine.Driver] = [:]
                for driver in drivers {
                    guard registered[driver.id] == nil else { throw .duplicate(driver.id) }
                    registered[driver.id] = driver
                }
                self.drivers = registered
            }
        }
    }

    extension Lint.Check.Execution {
        public init(
            process: Lint.Check.Engine.Process,
            linter: Lint.Check.Engine.Driver
        ) throws(Error) {
            try self.init(drivers: [.format(process: process), .lint(process: process), linter])
        }
    }

    extension Lint.Check.Execution {

        public func measure(
            _ subject: Lint.Check.Subject,
            profile: Lint.Check.Profile,
            engines selected: Set<Lint.Check.Engine.ID>? = nil
        ) async -> [Lint.Check.Measurement] {
            var measurements: [Lint.Check.Measurement] = []
            let governed = Swift.Dictionary(grouping: subject.governed.artifacts, by: \.kind)
            for engine in profile.engines {
                if let selected, !selected.contains(engine.id) { continue }
                guard let driver = drivers[engine.id] else {
                    measurements.append(
                        .init(
                            engine: engine.id,
                            subject: subject,
                            rules: .init(active: engine.rules, applicable: []),
                            files: Swift.Set(engine.artifactKinds).flatMap { governed[$0] ?? [] }.map(\.path.description),
                            verdict: .unmeasured([
                                .init(
                                    code: "missing-driver",
                                    detail: "no driver registered for \(engine.id.token)"
                                )
                            ])
                        )
                    )
                    continue
                }
                measurements.append(Self.split(await driver.measure(subject, engine), of: subject, engine: engine))
            }
            return measurements.sorted { $0.engine.token < $1.engine.token }
        }

        private static func split(
            _ measurement: Lint.Check.Measurement,
            of subject: Lint.Check.Subject,
            engine: Lint.Check.Profile.Engine
        ) -> Lint.Check.Measurement {
            let prefix = prefix(subject)
            let declared = subject.artifacts.compactMap {
                artifact -> (path: Swift.String, control: Lint.Check.Artifact.Purpose.Control)? in
                guard case .control(let control) = artifact.purpose else { return nil }
                return (prefix + artifact.path.description, control)
            }
            guard !declared.isEmpty else { return measurement }
            let controlFiles = Swift.Set(declared.map(\.path))
            let governed = { (file: Swift.String?) in !controlFiles.contains(file ?? "") }

            let observations = measurement.observations.filter { governed($0.file) }
            let applicableRules =
                measurement.observations.isEmpty
                ? measurement.rules.applicable
                : measurement.rules.applicable.filter(Swift.Set(observations.filter(\.applicable).map(\.rule)).contains)
            let verdict: Lint.Check.Measurement.Verdict
            let reported: [Lint.Check.Finding]?
            switch measurement.verdict {
            case .findings(let findings):
                reported = findings
                let kept = findings.filter { governed($0.diagnostic.location.file.path?.string) }
                verdict = kept.isEmpty ? .clean : .findings(kept)

            case .clean:
                reported = []
                verdict = .clean

            case .unmeasured, .notRequested:
                reported = nil
                verdict = measurement.verdict
            }

            let evidence: [Lint.Check.Rule.Control.Evidence] = declared.filter {
                $0.control.predicate.engine == engine.id
            }.map { declaration in
                let control = declaration.control
                guard let reported else {
                    let reasons: [Lint.Check.Reason] =
                        if case .unmeasured(let unmeasured) = measurement.verdict {
                            unmeasured
                        } else {
                            [.init(code: "control-not-requested", detail: control.identity)]
                        }
                    return .init(
                        identity: control.identity,
                        rule: control.predicate,
                        expectation: control.expectation,
                        actualFindings: 0,
                        verdict: .unmeasured(reasons)
                    )
                }
                let expected = control.expectation.count
                let actual = reported.count {
                    $0.rule == control.predicate && $0.diagnostic.location.file.path?.string == declaration.path
                }
                return .init(
                    identity: control.identity,
                    rule: control.predicate,
                    expectation: control.expectation,
                    actualFindings: actual,
                    verdict: actual == expected
                        ? .clean
                        : .findings([
                            .init(
                                code: "control-failed",
                                detail: "\(control.identity): expected \(expected) \(control.predicate.token) findings, found \(actual)"
                            )
                        ])
                )
            }

            return .init(
                engine: measurement.engine,
                subject: measurement.subject,
                rules: .init(active: measurement.rules.active, applicable: applicableRules),
                files: measurement.files.filter { governed($0) },
                observations: observations,
                suppressions: measurement.suppressions.filter { governed($0.diagnostic.location.file.path?.string) },
                repairs: measurement.repairs.filter { governed($0.file) },
                controls: measurement.controls + evidence,
                verdict: verdict
            )
        }

        public func plan(
            _ subject: Lint.Check.Subject,
            profile: Lint.Check.Profile,
            engines selected: Set<Lint.Check.Engine.ID>? = nil
        ) async -> [Lint.Check.Measurement] {
            var planned: [Lint.Check.Measurement] = []
            let engines = Swift.Dictionary(grouping: profile.engines, by: \.id)
            for measurement in await measure(subject, profile: profile, engines: selected) {
                guard case .findings(let findings) = measurement.verdict,
                    measurement.repairs.isEmpty,
                    let engine = engines[measurement.engine]?.first,
                    let rule = engine.rules.first,
                    engine.rules.count == 1,
                    let proposal = await drivers[measurement.engine]?.repair(subject, engine)
                else {
                    planned.append(measurement)
                    continue
                }
                let repairs = Self.evidence(proposal, of: subject, rule: rule)
                planned.append(
                    .init(
                        engine: measurement.engine,
                        subject: measurement.subject,
                        rules: measurement.rules,
                        files: measurement.files,
                        observations: measurement.observations,
                        suppressions: measurement.suppressions,
                        repairs: repairs,
                        controls: measurement.controls,
                        verdict: .findings(Self.repairable(findings, by: repairs))
                    )
                )
            }
            return planned
        }

        private static func prefix(_ subject: Lint.Check.Subject) -> Swift.String {
            subject.root.hasSuffix("/") ? subject.root : subject.root + "/"
        }

        private static func evidence(
            _ proposal: Lint.Check.Repair.Proposal,
            of subject: Lint.Check.Subject,
            rule: Lint.Check.Rule.ID
        ) -> [Lint.Check.Repair.Evidence] {
            let prefix = prefix(subject)
            let governed = Swift.Dictionary(grouping: subject.governed.artifacts) { prefix + $0.path.description }
            let edits = proposal.edits.compactMap { edit -> Lint.Check.Repair.Evidence? in
                let current = governed[edit.path]
                guard current != nil || !edit.path.hasPrefix(prefix) else { return nil }
                let disposition: Lint.Check.Repair.Evidence.Disposition =
                    if current?.contains(where: { $0.digest.hex == edit.expected }) == true {
                        .edits([.rewrite(path: edit.path, contents: Swift.String(decoding: edit.replacement, as: UTF8.self))])
                    } else {
                        .refused(.init(code: "stale-repair-evidence", detail: edit.path))
                    }
                return .init(file: edit.path, rule: rule, disposition: disposition)
            }
            return edits + proposal.refusals.map { .init(file: subject.root, rule: rule, disposition: .refused($0)) }
        }

        private static func repairable(
            _ findings: [Lint.Check.Finding],
            by repairs: [Lint.Check.Repair.Evidence]
        ) -> [Lint.Check.Finding] {
            let files = Swift.Set(
                repairs.compactMap { evidence in
                    if case .edits = evidence.disposition { evidence.file } else { nil }
                }
            )
            return findings.map { finding in
                guard let file = finding.diagnostic.location.file.path?.string, files.contains(file) else { return finding }
                return .init(rule: finding.rule, diagnostic: finding.diagnostic, repair: .automatic)
            }
        }
    }
#endif
