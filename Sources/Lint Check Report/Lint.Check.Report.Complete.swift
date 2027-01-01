#if Check
    import Git
    import Version

    extension Lint.Check.Report {
        public struct Complete: Sendable {
            public let report: Lint.Check.Report

            public init(
                _ report: Lint.Check.Report,
                expected commitment: Lint.Check.Report.Commitment
            ) throws(Error) {
                guard report.scope == .workspace else { throw .partial }
                guard report.references.isEmpty else { throw .references }
                guard report.commitment == commitment else { throw .commitment }
                guard !commitment.subjects.isEmpty, Self.isUnique(commitment.subjects.map(\.identity)), report.subjects == commitment.subjects
                else { throw .subjects }
                try Self.validate(commitment)
                try Self.validate(controls: report, commitment)
                try Self.validate(subjects: report, commitment)
                self.report = report
            }
        }
    }

    extension Lint.Check.Report.Complete {
        private static func isUnique<Element: Swift.Hashable>(_ elements: [Element]) -> Swift.Bool {
            Swift.Set(elements).count == elements.count
        }

        private static func isListed<Element: Swift.Hashable>(_ elements: [Element]) -> Swift.Bool {
            !elements.isEmpty && isUnique(elements)
        }

        private static func indexed<Key: Swift.Hashable, Value>(_ values: [Value], by key: (Value) -> Key) -> [Key: Value] {
            Swift.Dictionary(grouping: values, by: key).compactMapValues(\.first)
        }

        private static func artifacts(
            _ commitment: Lint.Check.Report.Commitment
        ) -> [Swift.String: Lint.Check.Artifact] {
            indexed(commitment.subjects.flatMap { subject in subject.artifacts.map { (key: key(subject.identity, $0.path), artifact: $0) } }, by: \.key)
                .mapValues(\.artifact)
        }

        private static func validate(_ commitment: Lint.Check.Report.Commitment) throws(Error) {
            guard isUnique(commitment.engines.map(\.id)), commitment.engines.allSatisfy({ isListed($0.artifactKinds) }),
                isUnique(commitment.rules.map(\.id)), isUnique(commitment.predicates.map(\.id))
            else { throw .commitment }
            let engines = indexed(commitment.engines) { $0.id }
            let predicates = indexed(commitment.predicates) { $0.id }
            let rules = Swift.Set(commitment.rules.map(\.id))
            let measured = Swift.Set(commitment.requirements.flatMap(\.rules))
            let controls = commitment.rules.flatMap(\.controls)
            guard isUnique(controls), !controls.contains(""),
                commitment.rules.allSatisfy({ rule in
                    guard let engine = engines[rule.id.engine] else { return false }
                    return !measured.contains(rule.id) || engine.controlPolicy == .transitionalExternal || !rule.controls.isEmpty
                }),
                commitment.predicates.allSatisfy({ isListed($0.artifactKinds) && rules.contains($0.id) })
            else { throw .commitment }

            let artifacts = artifacts(commitment)
            guard isUnique(commitment.requirements.map { $0.subject + "\u{0}" + $0.engine.token }),
                commitment.requirements.allSatisfy({ requirement in
                    isListed(requirement.artifacts) && isListed(requirement.rules)
                        && requirement.rules.allSatisfy { $0.engine == requirement.engine && rules.contains($0) }
                        && requirement.artifacts.allSatisfy { path in
                            guard let artifact = artifacts[key(requirement.subject, path)] else { return false }
                            return engines[requirement.engine]?.artifactKinds.contains(artifact.kind) == true
                        }
                }),
                isUnique(commitment.predicateRequirements.flatMap { requirement in requirement.artifacts.map { key(requirement.subject, $0) } }),
                commitment.predicateRequirements.allSatisfy({ requirement in
                    !requirement.artifacts.isEmpty && isListed(requirement.predicates)
                        && requirement.artifacts.allSatisfy { path in
                            guard let artifact = artifacts[key(requirement.subject, path)] else { return false }
                            return requirement.predicates.allSatisfy { predicates[$0]?.artifactKinds.contains(artifact.kind) == true }
                        }
                })
            else { throw .commitment }

            let asked = Swift.Set(commitment.predicateRequirements.flatMap(\.predicates))
            guard Swift.Set(commitment.requirements.map(\.engine)).union(asked.map(\.engine)) == Swift.Set(engines.keys),
                measured.union(asked) == rules, asked == Swift.Set(predicates.keys)
            else { throw .commitment }
        }

        private static func validate(
            controls report: Lint.Check.Report,
            _ commitment: Lint.Check.Report.Commitment
        ) throws(Error) {
            let measured = Swift.Set(commitment.requirements.flatMap(\.rules))
            let committed = commitment.rules.flatMap { rule in rule.controls.map { (key: key($0, rule.id), rule: rule.id) } }
            let keys = Swift.Set(committed.map(\.key))
            let declared = commitment.subjects.flatMap(\.artifacts).compactMap { artifact in
                if case .control(let control) = artifact.purpose { control } else { nil }
            }
            let expectations = indexed(declared) { key($0.identity, $0.predicate) }.mapValues(\.expectation)
            guard isUnique(declared.map(\.identity)), keys.isSuperset(of: expectations.keys),
                committed.allSatisfy({ measured.contains($0.rule) || expectations[$0.key] != nil })
            else { throw .commitment }

            let evidence = indexed(report.controls) { key($0.identity, $0.rule) }
            guard report.controls.count == committed.count, Swift.Set(evidence.keys) == keys else { throw .coverage("control evidence") }
            let transported = Swift.Dictionary(
                grouping: report.measurements.flatMap(\.controls),
                by: { key($0.identity, $0.rule) }
            )
            guard keys.isSuperset(of: transported.keys),
                evidence.allSatisfy({ key, expected in
                    let given = transported[key] ?? []
                    return given.allSatisfy { same($0, expected) } && (!given.isEmpty || !measured.contains(expected.rule))
                }),
                report.measurements.allSatisfy({ isUnique($0.controls.map(\.identity)) })
            else { throw .coverage("transported control evidence") }
            for control in report.controls {
                try validate(control, declared: expectations[key(control.identity, control.rule)])
            }
        }

        private static func validate(
            _ control: Lint.Check.Rule.Control.Evidence,
            declared expectation: Lint.Rule.Control.Expectation?
        ) throws(Error) {
            guard control.actualFindings >= 0, expectation == nil || expectation == control.expectation else {
                throw .coverage(control.identity)
            }
            let expected = control.expectation.count
            guard expected > 0 || control.expectation == .clean else { throw .commitment }
            guard isSound(control.verdict, isMet: control.actualFindings == expected) else { throw .coverage(control.identity) }
        }

        private static func isSound(_ verdict: Lint.Check.Artifact.Verdict, isMet: Swift.Bool) -> Swift.Bool {
            switch verdict {
            case .clean: isMet
            case .findings(let reasons): !isMet && !reasons.isEmpty
            case .unmeasured: false
            }
        }

        private static func validate(
            subjects report: Lint.Check.Report,
            _ commitment: Lint.Check.Report.Commitment
        ) throws(Error) {
            let owners = Swift.Set(commitment.subjects.map(\.identity))
            let measurements = Swift.Dictionary(grouping: report.measurements, by: \.subject.identity)
            let requirements = Swift.Dictionary(grouping: commitment.requirements, by: \.subject)
            let predicates = indexed(
                commitment.predicateRequirements.flatMap { requirement in
                    requirement.artifacts.map { (key: key(requirement.subject, $0), predicates: requirement.predicates) }
                },
                by: \.key
            ).mapValues(\.predicates)
            let evidence = Swift.Dictionary(grouping: report.artifacts) { key(key($0.subject, $0.artifact.path), $0.predicate) }
            for subject in commitment.subjects {
                guard isListed(subject.artifacts.map(\.path)), subject.artifacts.allSatisfy({ isSound($0, owners: owners) }) else {
                    throw .artifacts(subject.identity)
                }
                let required = requirements[subject.identity] ?? []
                try validate(measurements[subject.identity] ?? [], of: subject, required)

                let read = Swift.Set(required.flatMap(\.artifacts))
                for artifact in subject.artifacts {
                    let key = key(subject.identity, artifact.path)
                    let asked = predicates[key] ?? []
                    let isControl = if case .control = artifact.purpose { true } else { false }
                    guard read.contains(artifact.path) || isControl || !asked.isEmpty else { throw .artifacts(subject.identity) }
                    for predicate in asked {
                        guard let given = evidence[Self.key(key, predicate)], given.count == 1,
                            given.allSatisfy({ $0.artifact == artifact && isSound($0.verdict, isMet: $0.actual == $0.expected) })
                        else {
                            throw .artifacts(subject.identity)
                        }
                    }
                }
            }
            guard report.measurements.count == commitment.requirements.count else { throw .engines("unexpected measurement") }
            guard report.artifacts.count == predicates.values.joined().count else { throw .artifacts("unexpected evidence") }
        }

        private static func isSound(_ artifact: Lint.Check.Artifact, owners: Swift.Set<Swift.String>) -> Swift.Bool {
            guard !artifact.digest.hex.isEmpty else { return false }
            switch artifact.provenance {
            case .authored: return artifact.purpose != .generatedPolicy

            case .generated(let binding):
                return !binding.owner.identity.isEmpty && owners.contains(binding.owner.identity) && !binding.input.isEmpty
                    && !binding.revision.value.isEmpty && !binding.digest.hex.isEmpty
            }
        }

        private static func validate(
            _ measurements: [Lint.Check.Measurement],
            of subject: Lint.Check.Subject,
            _ requirements: [Lint.Check.Report.Commitment.Requirement]
        ) throws(Error) {
            let engines = indexed(measurements) { $0.engine }
            guard measurements.count == requirements.count else { throw .engines(subject.identity) }
            for requirement in requirements {
                guard let measurement = engines[requirement.engine] else { throw .engines(subject.identity) }
                guard measurement.subject == subject else {
                    throw .coverage("\(subject.identity): the measurement names another subject than the commitment")
                }
                let root = subject.root.hasSuffix("/") ? subject.root : subject.root + "/"
                guard measurement.files == requirement.artifacts.map({ root + $0.description }).sorted() else {
                    throw .coverage("\(subject.identity): the files measured for \(requirement.engine.token) differ from the files committed")
                }
                guard Swift.Set(measurement.rules.active) == Swift.Set(requirement.rules),
                    measurement.rules.active.count == requirement.rules.count
                else {
                    throw .coverage("\(subject.identity): the rules active for \(requirement.engine.token) differ from the rules committed")
                }
                try validate(measurement)
            }
        }

        private static func validate(_ measurement: Lint.Check.Measurement) throws(Error) {
            let subject = measurement.subject.identity
            var observed = indexed(measurement.observations) { key($0.file, $0.rule) }
            guard observed.count == measurement.observations.count else { throw .coverage("\(subject): an observation repeats") }
            for file in measurement.files {
                for rule in measurement.rules.active {
                    guard let observation = observed.removeValue(forKey: key(file, rule)) else {
                        throw .coverage("\(subject): a file and rule pair has no observation")
                    }
                    guard observation.coverage == .measured else {
                        throw .coverage("\(subject): a file and rule pair was not measured")
                    }
                }
            }
            guard observed.isEmpty else { throw .coverage("\(subject): an observation names another file or rule") }
            let applied = measurement.observations.filter(\.applicable)
            guard isUnique(measurement.rules.applicable), Swift.Set(applied.map(\.rule)) == Swift.Set(measurement.rules.applicable) else {
                throw .coverage("\(subject): the applicable rules differ from the observations")
            }
            let applicable = Swift.Set(applied.map { key($0.file, $0.rule) })
            guard measurement.suppressions.allSatisfy({ isSound($0, applicable: applicable) }) else {
                throw .coverage("\(subject): a suppression has no applicable file and rule, or no message")
            }
            guard isUnique(measurement.suppressions.map(identity)) else {
                throw .coverage("\(subject): two suppressions have the same identity")
            }
            let repairs = measurement.repairs.map { key($0.file, $0.rule) }
            guard applicable.isSuperset(of: repairs) else {
                throw .coverage("\(subject): a repair has no applicable file and rule")
            }
            guard isUnique(repairs) else { throw .coverage("\(subject): two repairs have the same file and rule") }
            let suppressed = measurement.suppressions.map { key($0.diagnostic.location.file.path?.string, $0.rule) }
            switch measurement.verdict {
            case .clean:
                guard Swift.Set(repairs) == Swift.Set(suppressed) else {
                    throw .coverage("\(subject): a clean verdict whose repairs differ from its suppressions")
                }

            case .findings(let findings):
                guard isListed(findings.map(identity)), findings.allSatisfy({ isSound($0, applicable: applicable) }),
                    Swift.Set(repairs) == Swift.Set(suppressed + findings.map { key($0.diagnostic.location.file.path?.string, $0.rule) })
                else {
                    throw .coverage(
                        "\(subject): a findings verdict that is empty, repeats a finding, names a file and rule not applicable, or whose repairs differ from its findings"
                    )
                }

            case .unmeasured(let reasons):
                guard !reasons.isEmpty, reasons.allSatisfy({ !$0.code.isEmpty && !$0.detail.isEmpty }) else {
                    throw .coverage("\(subject): an unmeasured verdict with no reason or an empty reason")
                }
                throw .coverage("\(subject): an unmeasured verdict")

            case .notRequested:
                throw .coverage("\(subject): a verdict that was not requested")
            }
        }

        private static func isSound(_ finding: Lint.Check.Finding, applicable: Swift.Set<Swift.String>) -> Swift.Bool {
            applicable.contains(key(finding.diagnostic.location.file.path?.string, finding.rule)) && !finding.diagnostic.message.isEmpty
        }

        private static func key(_ name: Swift.String?, _ rule: Lint.Check.Rule.ID) -> Swift.String {
            (name ?? "") + "\u{0}" + rule.engine.token + "\u{0}" + rule.token
        }

        private static func key(_ subject: Swift.String, _ path: Git.Path) -> Swift.String {
            subject + "\u{0}" + path.description
        }

        private static func identity(_ finding: Lint.Check.Finding) -> Swift.String {
            let location = finding.diagnostic.location
            return [
                finding.rule.engine.token,
                finding.rule.token,
                location.file.path?.string ?? location.file.id,
                location.line.description,
                location.column.description,
                finding.diagnostic.identifier,
                finding.diagnostic.message,
            ].joined(separator: "\u{0}")
        }

        private static func same(
            _ lhs: Lint.Check.Rule.Control.Evidence,
            _ rhs: Lint.Check.Rule.Control.Evidence
        ) -> Swift.Bool {
            lhs.expectation == rhs.expectation && lhs.actualFindings == rhs.actualFindings && same(lhs.verdict, rhs.verdict)
        }

        private static func same(
            _ lhs: Lint.Check.Artifact.Verdict,
            _ rhs: Lint.Check.Artifact.Verdict
        ) -> Swift.Bool {
            switch (lhs, rhs) {
            case (.clean, .clean): true
            case (.findings(let left), .findings(let right)): left == right
            case (.unmeasured(let left), .unmeasured(let right)): left == right
            default: false
            }
        }
    }
#endif
