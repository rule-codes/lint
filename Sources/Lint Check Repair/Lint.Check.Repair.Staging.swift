#if Check
    import Byte
    import Git
    extension Lint.Check.Repair {
        public struct Staging: Sendable {
            public let subject: Lint.Check.Subject
            public let binding: Lint.Check.Subject.Binding
            public let profile: Lint.Check.Profile.Digest
            public let sources: Lint.Check.Files.Digest
            public let files: [Staged.File]
            public let operations: [Operation]
            public let refusals: [Refusal]
            private let engines: Swift.Set<Lint.Check.Engine.ID>
            private let selectedEvidence: Swift.Set<Lint.Check.Repair.Evidence.ID>

            public init(
                subject: Lint.Check.Subject,
                profile: Lint.Check.Profile.Digest,
                sources: Lint.Check.Files.Digest,
                measurements: [Lint.Check.Measurement],
                fileSystem: Disk
            ) throws(Lint.Check.Reason) {
                var staged: [Git.Path: Staged.File] = [:]
                for relative in subject.paths(of: .swift) {
                    guard staged[relative] == nil else {
                        throw .init(code: "path-collision", detail: relative.description)
                    }
                    switch fileSystem.read(relative.description) {
                    case .success(let contents):
                        staged[relative] = .init(path: relative, contents: contents)

                    case .failure(let reason): throw reason
                    }
                }
                let initial = staged.values.sorted(by: { $0.path < $1.path })
                guard Lint.Check.Files.digest(initial) == sources else {
                    throw .init(code: "stale-sources", detail: sources.hex)
                }

                var selectedEvidence: Swift.Set<Lint.Check.Repair.Evidence.ID> = []
                for measurement in measurements {
                    guard case .findings(let findings) = measurement.verdict else { continue }
                    for finding in findings where finding.repair == .automatic {
                        selectedEvidence.insert(Self.id(finding))
                    }
                }

                var operations: [Operation] = []
                var refusals: [Refusal] = []
                var affected: Swift.Set<Git.Path> = []
                var observedEvidence: Swift.Set<Lint.Check.Repair.Evidence.ID> = []
                let sorted = measurements.sorted { $0.engine.token < $1.engine.token }
                let engines = Swift.Set(sorted.map(\.engine))
                guard engines.count == sorted.count else {
                    throw .init(code: "duplicate-engine", detail: subject.identity)
                }
                for measurement in sorted {
                    guard measurement.subject == subject else {
                        throw .init(code: "stale-subject", detail: measurement.subject.identity)
                    }
                    let suppressions = measurement.suppressions.filter {
                        selectedEvidence.contains(Self.id($0))
                    }
                    if !suppressions.isEmpty {
                        refusals.append(.init(.init(code: "suppression", detail: measurement.engine.token)))
                    }
                    switch measurement.verdict {
                    case .unmeasured(let reasons): refusals.append(contentsOf: reasons.map(Refusal.init))

                    case .notRequested:
                        refusals.append(.init(.init(code: "not-requested", detail: measurement.engine.token)))

                    case .clean:
                        guard !measurement.repairs.contains(where: { selectedEvidence.contains($0.id) })
                        else {
                            refusals.append(.init(.init(code: "non-idempotent", detail: measurement.engine.token)))
                            continue
                        }

                    case .findings: break
                    }
                    for evidence in measurement.repairs
                    where selectedEvidence.contains(evidence.id) {
                        observedEvidence.insert(evidence.id)
                        switch evidence.disposition {
                        case .unchanged:
                            refusals.append(
                                .init(.init(code: "repair-selection", detail: "automatic evidence was unchanged"))
                            )

                        case .refused:
                            refusals.append(
                                .init(.init(code: "repair-selection", detail: "automatic evidence was refused"))
                            )

                        case .edits(let edits):
                            guard edits.count == 1, case .rewrite(let path, let contents)? = edits.first else {
                                refusals.append(
                                    .init(
                                        .init(
                                            code: "repair-selection",
                                            detail: "automatic evidence was not one rewrite"
                                        )
                                    )
                                )
                                continue
                            }
                            operations.append(
                                try Self.rewrite(
                                    try Self.relative(path, root: subject.root),
                                    contents: [Byte](utf8: contents),
                                    files: &staged,
                                    affected: &affected
                                )
                            )
                        }
                    }
                }
                for id in selectedEvidence.subtracting(observedEvidence).sorted(by: Self.ordered) {
                    refusals.append(
                        .init(
                            .init(
                                code: "repair-selection",
                                detail: "automatic evidence is missing for \(id.rule.token) at \(id.file)"
                            )
                        )
                    )
                }
                self.subject = subject
                do throws(JSON.Error) {
                    self.binding = try subject.binding
                } catch {
                    throw .init(code: "unwritable-subject", detail: "\(subject.identity): \(error)")
                }
                self.profile = profile
                self.sources = sources
                self.files = staged.values.sorted(by: { $0.path < $1.path })
                self.operations = operations
                self.refusals = refusals
                self.engines = engines
                self.selectedEvidence = selectedEvidence
            }
        }
    }

    extension Lint.Check.Repair.Staging {

        public func finish(remeasured: [Lint.Check.Measurement]) -> Lint.Check.Repair.Plan {
            var refusals = self.refusals
            let repeated = Swift.Set(remeasured.map(\.engine))
            if repeated != engines || repeated.count != remeasured.count {
                refusals.append(.init(.init(code: "remeasurement-engines", detail: subject.identity)))
            }
            let evidenceByEngine = Swift.Dictionary(grouping: selectedEvidence, by: \.rule.engine)
            for measurement in remeasured {
                guard measurement.subject == subject else {
                    refusals.append(.init(.init(code: "stale-subject", detail: measurement.subject.identity)))
                    continue
                }
                guard
                    !measurement.repairs.contains(where: {
                        selectedEvidence.contains($0.id) && Self.actionable($0)
                    })
                else {
                    refusals.append(.init(.init(code: "non-idempotent", detail: measurement.engine.token)))
                    continue
                }
                if measurement.suppressions.contains(where: { selectedEvidence.contains(Self.id($0)) }) {
                    refusals.append(.init(.init(code: "suppression", detail: measurement.engine.token)))
                    continue
                }
                let required = evidenceByEngine[measurement.engine] ?? []
                if !required.isEmpty {
                    let complete = required.allSatisfy { id in
                        measurement.files.contains(id.file)
                            && measurement.rules.active.contains(id.rule)
                            && measurement.rules.applicable.contains(id.rule)
                            && measurement.observations.contains { observation in
                                observation.file == id.file && observation.rule == id.rule
                                    && observation.applicable && observation.coverage == .measured
                            }
                    }
                    if !complete {
                        refusals.append(
                            .init(.init(code: "incomplete-remeasurement", detail: measurement.engine.token))
                        )
                        continue
                    }
                }
                switch measurement.verdict {
                case .clean: break

                case .findings(let findings):
                    if findings.contains(where: {
                        selectedEvidence.contains(Self.id($0)) && $0.repair == .automatic
                    }) {
                        refusals.append(
                            .init(.init(code: "postmeasurement-findings", detail: measurement.engine.token))
                        )
                    }

                case .unmeasured(let reasons): refusals.append(contentsOf: reasons.map(Lint.Check.Repair.Refusal.init))

                case .notRequested:
                    refusals.append(.init(.init(code: "not-requested", detail: measurement.engine.token)))
                }
            }
            return Lint.Check.Repair.Plan(
                subject: binding,
                profile: profile,
                sources: sources,
                operations: operations,
                refusals: refusals,
                postconditions: files.map {
                    .file(path: $0.path.description, digest: Lint.Check.Files.digest(of: $0.contents))
                }
            )
        }

        private static func rewrite(
            _ path: Git.Path,
            contents: [Byte],
            files: inout [Git.Path: Lint.Check.Repair.Staged.File],
            affected: inout Swift.Set<Git.Path>
        ) throws(Lint.Check.Reason) -> Lint.Check.Repair.Operation {
            guard affected.insert(path).inserted else {
                throw .init(code: "overlapping-engine-conflict", detail: path.description)
            }
            guard let original = files[path]?.contents else {
                throw .init(code: "malformed-rewrite", detail: path.description)
            }
            files[path] = .init(path: path, contents: contents)
            return .rewrite(path: path, expected: Lint.Check.Files.digest(of: original), replacement: contents)
        }

        private static func relative(
            _ text: Swift.String,
            root: Swift.String
        ) throws(Lint.Check.Reason) -> Git.Path {
            let relative: Swift.String
            let prefix = root.hasSuffix("/") ? root : root + "/"
            if text.hasPrefix(prefix) {
                relative = Swift.String(text.dropFirst(prefix.count))
            } else if text.hasPrefix("/") {
                throw .init(code: "path-escape", detail: text)
            } else {
                relative = text
            }
            guard let tracked = Git.Path(rawValue: relative) else { throw .init(code: "path-escape", detail: text) }
            return tracked
        }

        private static func id(_ finding: Lint.Check.Finding) -> Lint.Check.Repair.Evidence.ID {
            .init(
                file: finding.diagnostic.location.file.path?.string ?? finding.diagnostic.location.file.id,
                rule: finding.rule
            )
        }

        private static func actionable(_ evidence: Lint.Check.Repair.Evidence) -> Swift.Bool {
            switch evidence.disposition {
            case .edits, .refused: true
            case .unchanged: false
            }
        }

        private static func ordered(
            _ lhs: Lint.Check.Repair.Evidence.ID,
            _ rhs: Lint.Check.Repair.Evidence.ID
        ) -> Swift.Bool {
            (lhs.rule.engine.token, lhs.rule.token, lhs.file)
                < (rhs.rule.engine.token, rhs.rule.token, rhs.file)
        }
    }
#endif
