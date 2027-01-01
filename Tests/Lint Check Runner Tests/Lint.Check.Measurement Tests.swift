#if Check
    import Cardinal
    import File_System
    import Git
    import Lint
    import Lint_Place
    import Lint_Check
    import Testing

    @testable import Lint_Check_Runner

    private func subject(_ paths: [Git.Path], root: Swift.String = "/repo") -> Lint.Check.Subject {
        .init(
            identity: "rule-codes/example@0123456789abcdef0123456789abcdef01234567",
            root: root,
            artifacts: paths.map {
                .init(path: $0, kind: .swift, purpose: .governedSource, provenance: .authored, digest: .init("00"))
            }
        )
    }

    private func outcome(files: [Swift.String], rule: Swift.String) throws(File.Path.Error) -> Lint.Run.Outcome {
        let ruleID = Lint.Rule.ID(rule)
        let paths = try files.map { file throws(File.Path.Error) in try File.Path(file) }
        let observations: [Lint.Run.Observation] = paths.map {
            .init(
                file: $0,
                rule: ruleID,
                coverage: .measured,
                applicability: .applicable
            )
        }
        return Lint.Run.Outcome(
            files: paths,
            rules: [ruleID],
            observations: observations,
            controls: [
                .init(
                    identity: .init("control"),
                    rule: ruleID,
                    expectation: .clean,
                    actualFindings: 0,
                    coverage: .measured
                )
            ]
        )
    }

    @Test
    func `a generated file the linter did not read is not a file mismatch`() throws {
        let engine = Lint.Check.Engine.ID("swift-linter")
        let rule = Lint.Check.Rule.ID(engine: engine, token: "comment in source")
        let subject = subject(["Package.swift", "Sources/A/A.swift", "Sources/A/Policy.swift"])
        let result = try outcome(files: ["/repo/Package.swift", "/repo/Sources/A/A.swift"], rule: rule.token)

        let measured = Lint.Check.Measurement.linter(
            engine: engine,
            subject: subject,
            rules: [rule],
            generated: ["Sources/A/Policy.swift"],
            outcome: result
        )
        #expect(measured.files == ["/repo/Package.swift", "/repo/Sources/A/A.swift"])
        guard case .clean = measured.verdict else {
            Issue.record("expected a clean measurement, got \(measured.verdict)")
            return
        }

        let mismatched = Lint.Check.Measurement.linter(
            engine: engine,
            subject: subject,
            rules: [rule],
            outcome: result
        )
        guard case .unmeasured(let reasons) = mismatched.verdict else {
            Issue.record("a file the linter skipped without cause must stay a mismatch")
            return
        }
        #expect(reasons.map(\.code) == ["file-mismatch"])
    }

    @Test
    func `a manifest the rule cannot read is an error finding of that rule, not an unmeasured report`() throws {
        let file = File.Path("/package/Package.swift")
        let rule = Lint.Rule.ID("bare string dependency")
        let outcome = Lint.Run.Outcome(
            files: [file],
            rules: [rule],
            observations: [
                .init(
                    file: file,
                    rule: rule,
                    coverage: .unmeasured(.unsupportedSourceShape("expected exactly one Package initializer; found 0")),
                    applicability: .applicable
                )
            ]
        )
        let read = Lint.Check.Measurement.unreadable(outcome)
        #expect(read.observations.map(\.coverage) == [.measured])
        #expect(read.findings.count == 1)
        let finding = try #require(read.findings.first)
        #expect(finding.record.severity == .error)
        #expect(finding.record.identifier == "bare string dependency")
        #expect(finding.record.message.contains("expected exactly one Package initializer; found 0"))
        #expect(read.repairs.map(\.rule) == [rule])
    }

    @Test
    func `a file without semantic context stays unmeasured`() {
        let file = File.Path("/package/Sources/A/A.swift")
        let rule = Lint.Rule.ID("raw concept")
        let outcome = Lint.Run.Outcome(
            files: [file],
            rules: [rule],
            observations: [
                .init(file: file, rule: rule, coverage: .unmeasured(.missingSemanticContext), applicability: .applicable)
            ]
        )
        let read = Lint.Check.Measurement.unreadable(outcome)
        #expect(read == outcome)
    }

    private let engine = Lint.Check.Engine.ID("swift-linter")
    private let file = File.Path("/repo/A.swift")

    private func linted(
        _ outcome: Lint.Run.Outcome,
        rules: [Swift.String] = ["r"],
        paths: [Git.Path] = ["A.swift"],
        root: Swift.String = "/repo"
    ) -> Lint.Check.Measurement {
        .linter(engine: engine, subject: subject(paths, root: root), rules: rules.map { .init(engine: engine, token: $0) }, outcome: outcome)
    }

    private func finding(_ rule: Swift.String, in file: File.Path = file) -> Lint.Finding {
        .init(record: .init(location: .init(fileID: file.string, filePath: file, line: 1, column: 1), severity: .error, identifier: rule, message: "m"))
    }

    private func reasons(_ measurement: Lint.Check.Measurement) -> [Lint.Check.Reason] {
        guard case .unmeasured(let reasons) = measurement.verdict else { return [] }
        return reasons
    }

    @Test
    func `a measurement without files or without rules says so`() {
        #expect(reasons(linted(.init(), paths: [])) == [.init(code: "zero-files", detail: "no source files")])
        #expect(reasons(linted(.init(files: [file]), rules: [])) == [.init(code: "zero-rules", detail: "no active rules")])
        #expect(reasons(linted(.init())) == [.init(code: "file-mismatch", detail: "linter measured 0 files, expected 1")])
        guard case .clean = linted(.init(files: [file]), root: "/repo/").verdict else {
            Issue.record("a root that ends in a slash names the same files")
            return
        }
    }

    @Test
    func `a finding can be repaired only by the one proposal for its file and rule`() throws {
        let edits = Lint.Rule.Repair.Proposal.edits([
            .rewrite(path: "/repo/A.swift", contents: "a"), .create(path: "/repo/B.swift", contents: "b"),
            .move(from: "/repo/C.swift", to: "/repo/D.swift"), .delete(path: "/repo/E.swift"),
        ])
        let rules = ["edited", "none", "refused", "same", "twice"]
        let measured = linted(
            .init(
                findings: rules.map { finding($0) },
                suppressed: [finding("edited")],
                files: [file],
                repairs: [
                    .init(file: file, rule: "edited", proposal: edits), .init(file: file, rule: "same", proposal: .unchanged),
                    .init(file: file, rule: "refused", proposal: .refused(.ambiguousRepair("two"))),
                    .init(file: file, rule: "twice", proposal: edits), .init(file: file, rule: "twice", proposal: .unchanged),
                    .init(file: "/repo/Other.swift", rule: "none", proposal: edits),
                ]
            ),
            rules: rules
        )
        guard case .findings(let findings) = measured.verdict else {
            Issue.record("the findings are gone")
            return
        }
        #expect(findings.map(\.rule.token) == rules)
        #expect(
            findings.map(\.repair) == [
                .automatic, .unavailable(.init(code: "repair-unavailable", detail: "repair unavailable")),
                .unavailable(.init(code: "ambiguous-repair", detail: "two")), .unavailable(.init(code: "unchanged", detail: "no edits proposed")),
                .unavailable(.init(code: "ambiguous-repair", detail: "more than one repair proposed")),
            ]
        )
        #expect(measured.suppressions.map(\.repair) == [.automatic])
        #expect(
            measured.repairs.first { $0.rule.token == "edited" && $0.file == "/repo/A.swift" }?.disposition
                == .edits([
                    .rewrite(path: "/repo/A.swift", contents: "a"), .create(path: "/repo/B.swift", contents: "b"),
                    .move(from: "/repo/C.swift", to: "/repo/D.swift"), .delete(path: "/repo/E.swift"),
                ])
        )
    }

    @Test
    func `a finding without a path is matched by the name of its file`() {
        let record = Diagnostic.Record(
            location: .init(fileID: "/repo/A.swift", filePath: nil, line: 1, column: 1),
            severity: .error,
            identifier: "r",
            message: "m"
        )
        let measured = linted(
            .init(findings: [.init(record: record)], files: [file], repairs: [.init(file: file, rule: "r", proposal: .unchanged)])
        )
        guard case .findings(let findings) = measured.verdict else {
            Issue.record("the finding is gone")
            return
        }
        #expect(findings.map(\.repair) == [.unavailable(.init(code: "unchanged", detail: "no edits proposed"))])
    }

    @Test
    func `each reason a rule gives for not measuring keeps its own code`() {
        let given: [Lint.Rule.Reason] = [.missingSemanticContext, .repairUnavailable, .ambiguousRepair("a"), .other(code: "c", detail: "d")]
        let measured = linted(
            .init(
                files: [file],
                rules: ["r", "s"],
                observations: given.map { .init(file: file, rule: "r", coverage: .unmeasured($0), applicability: .inapplicable) }
                    + [.init(file: file, rule: "s", coverage: .measured, applicability: .applicable)]
            )
        )
        #expect(
            reasons(measured) == [
                .init(code: "missing-semantic-context", detail: "missing semantic context"),
                .init(code: "repair-unavailable", detail: "repair unavailable"), .init(code: "ambiguous-repair", detail: "a"),
                .init(code: "c", detail: "d"),
            ]
        )
        #expect(measured.observations.map(\.applicable) == [false, false, false, false, true])
        #expect(measured.observations.last?.coverage == .measured)
        #expect(measured.rules.applicable.map(\.token) == ["s"])
    }

    @Test
    func `a control holds only when it gives the findings it promises`() {
        func control(
            _ identity: Swift.String,
            _ expectation: Lint.Rule.Control.Expectation,
            _ actual: Cardinal,
            _ coverage: Lint.Rule.Coverage = .measured
        )
            -> Lint.Run.Control.Evidence
        {
            .init(identity: .init(identity), rule: "r", expectation: expectation, actualFindings: actual, coverage: coverage)
        }
        let controls = linted(
            .init(
                files: [file],
                controls: [
                    control("a", .clean, 0), control("b", .findings(2), 2), control("c", .findings(2), 1),
                    control("d", .clean, 0, .unmeasured(.unsupportedSourceShape("odd"))),
                ]
            )
        ).controls
        #expect(controls.map(\.identity) == ["a", "b", "c", "d"])
        #expect(controls.map(\.expectation) == [.clean, .findings(2), .findings(2), .clean])
        #expect(controls.map(\.actualFindings) == [0, 2, 1, 0])
        #expect(
            controls.map { control -> [Lint.Check.Reason] in
                switch control.verdict {
                case .clean: []
                case .findings(let reasons), .unmeasured(let reasons): reasons
                }
            } == [
                [], [], [.init(code: "control-count", detail: "expected 2, received 1")],
                [.init(code: "unsupported-source-shape", detail: "odd")],
            ]
        )
        guard case .findings = controls[2].verdict, case .unmeasured = controls[3].verdict else {
            Issue.record("a control that fails and a control that was not measured are told apart")
            return
        }
    }

    @Test
    func `a file the rule cannot read keeps the proposal it has`() {
        let proposal = Lint.Run.Repair.Proposal(file: file, rule: "r", proposal: .unchanged)
        let elsewhere = Lint.Run.Repair.Proposal(file: "/repo/B.swift", rule: "r", proposal: .unchanged)
        let other = Lint.Run.Repair.Proposal(file: file, rule: "s", proposal: .unchanged)
        let unread = Lint.Run.Observation(file: file, rule: "r", coverage: .unmeasured(.unsupportedSourceShape("odd")), applicability: .inapplicable)
        #expect(Lint.Check.Measurement.unreadable(.init(observations: [unread], repairs: [proposal])).repairs == [proposal])
        let read = Lint.Check.Measurement.unreadable(.init(observations: [unread], repairs: [elsewhere, other]))
        #expect(read.repairs == [elsewhere, other, .init(file: file, rule: "r", proposal: .refused(.unsupportedSourceShape("odd")))])
        #expect(read.observations.map(\.applicability) == [.applicable])
    }
#endif
