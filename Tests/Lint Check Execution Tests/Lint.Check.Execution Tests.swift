#if Check
    import Byte
    import Git
    import Path
    import Lint_Check_Execution
    import Lint_Check
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Version

    extension Lint.Check.Execution {
        @Suite struct Test {
            static let lint = Lint.Check.Engine.ID("lint")
            static let format = Lint.Check.Engine.ID("format")
            static let length = Lint.Check.Rule.ID(engine: lint, token: "length")
            static let order = Lint.Check.Rule.ID(engine: lint, token: "order")
            static let indent = Lint.Check.Rule.ID(engine: format, token: "indent")
            static let reason = Lint.Check.Reason(code: "code", detail: "detail")
            static let a = "/shop/A.swift"
            static let long = "/shop/Long.swift"
            static let bytes: [Byte] = [Byte](utf8: "hi")

            static func artifact(
                _ path: Git.Path,
                kind: Lint.Check.Artifact.Kind = .swift,
                purpose: Lint.Check.Artifact.Purpose = .governedSource
            ) -> Lint.Check.Artifact {
                .init(path: path, kind: kind, purpose: purpose, provenance: .authored, digest: .init("00"))
            }

            static func control(
                _ path: Git.Path,
                _ rule: Lint.Check.Rule.ID,
                _ expectation: Lint.Rule.Control.Expectation
            ) -> Lint.Check.Artifact {
                artifact(path, purpose: .control(.init(identity: "control " + path.description, predicate: rule, expectation: expectation)))
            }

            static let sources = [artifact("A.swift"), artifact("B.swift"), artifact("lint.yml", kind: .configuration)]
            static let controls = [
                control("Long.swift", length, .findings(1)), control("Short.swift", length, .clean), control("Tab.swift", indent, .findings(1)),
            ]

            static func subject(_ artifacts: [Lint.Check.Artifact], root: Swift.String = "/shop") -> Lint.Check.Subject {
                .init(identity: "shop", root: root, artifacts: artifacts)
            }

            static func engine(
                _ id: Lint.Check.Engine.ID,
                _ kinds: [Lint.Check.Artifact.Kind] = [.swift],
                rules: [Lint.Check.Rule.ID]
            ) -> Lint.Check.Profile.Engine {
                .init(
                    id: id,
                    executable: "/bin/false",
                    tool: .init("00"),
                    artifactKinds: kinds,
                    rules: rules,
                    configuration: .init(digest: .init("00"), path: "/dev/null")
                )
            }

            static func profile(_ engines: Lint.Check.Profile.Engine...) -> Lint.Check.Profile {
                .init(revision: "1", engines: engines)
            }

            static func finding(_ file: Swift.String?, _ rule: Lint.Check.Rule.ID = Self.length) -> Lint.Check.Finding {
                .init(
                    rule: rule,
                    diagnostic: .init(
                        location: .init(fileID: file ?? "nowhere", filePath: file.map { "\($0)" }, line: 3, column: 1),
                        severity: .error,
                        identifier: rule.token,
                        message: "too long"
                    ),
                    repair: .guarded
                )
            }

            static func measurement(
                _ subject: Lint.Check.Subject,
                engine: Lint.Check.Engine.ID = Self.lint,
                active: [Lint.Check.Rule.ID] = [Self.length],
                applicable: [Lint.Check.Rule.ID] = [Self.length],
                files: [Swift.String] = [Self.a, Self.long],
                observations: [Lint.Check.Rule.Observation] = [],
                suppressions: [Lint.Check.Finding] = [],
                repairs: [Lint.Check.Repair.Evidence] = [],
                verdict: Lint.Check.Measurement.Verdict
            ) -> Lint.Check.Measurement {
                .init(
                    engine: engine,
                    subject: subject,
                    rules: .init(active: active, applicable: applicable),
                    files: files,
                    observations: observations,
                    suppressions: suppressions,
                    repairs: repairs,
                    verdict: verdict
                )
            }

            static func driver(
                _ id: Lint.Check.Engine.ID = Self.lint,
                proposal: Lint.Check.Repair.Proposal = .init(edits: []),
                measure: @escaping @Sendable (Lint.Check.Subject) -> Lint.Check.Measurement
            ) -> Lint.Check.Engine.Driver {
                .init(id: id, measure: { subject, _ in measure(subject) }, repair: { _, _ in proposal })
            }

            static func findings(_ measurement: Lint.Check.Measurement) -> [Lint.Check.Finding]? {
                switch measurement.verdict {
                case .findings(let findings): findings
                case .clean: []
                case .unmeasured, .notRequested: nil
                }
            }

            static func reasons(_ verdict: Lint.Check.Artifact.Verdict) -> [Lint.Check.Reason]? {
                switch verdict {
                case .clean: []
                case .findings(let reasons): reasons
                case .unmeasured: nil
                }
            }

            @Test func `two drivers of one engine are refused`() {
                #expect(throws: Lint.Check.Execution.Error.duplicate(Self.lint)) {
                    try Lint.Check.Execution(drivers: [Self.driver { Self.measurement($0, verdict: .clean) }, Self.driver { Self.measurement($0, verdict: .clean) }])
                }
            }

            @Test func `the three engines stand beside each other`() throws {
                let process = Lint.Check.Engine.Process { _, _, _, _ in .init(status: 0, output: "", diagnostics: "") }
                _ = try Lint.Check.Execution(process: process, linter: Self.driver { Self.measurement($0, verdict: .clean) })
                #expect(throws: Lint.Check.Execution.Error.self) {
                    try Lint.Check.Execution(process: process, linter: Self.driver(.init("swiftlint")) { Self.measurement($0, verdict: .clean) })
                }
                #expect(throws: Lint.Check.Execution.Error.self) {
                    try Lint.Check.Execution(process: process, linter: Self.driver(.init("swift-format")) { Self.measurement($0, verdict: .clean) })
                }
            }

            @Test(.hang)
            func `each engine that was asked is measured, in order, and one without a driver says so`() async throws {
                let execution = try Lint.Check.Execution(drivers: [Self.driver { Self.measurement($0, verdict: .clean) }])
                let profile = Self.profile(Self.engine(Self.lint, rules: [Self.length]), Self.engine(Self.format, [.configuration, .swift], rules: [Self.indent]))
                let subject = Self.subject(Self.sources + Self.controls)
                let all = await execution.measure(subject, profile: profile)
                #expect(all.map(\.engine) == [Self.format, Self.lint])
                let missing = try #require(all.first)
                #expect(missing.files == ["A.swift", "B.swift", "lint.yml"])
                #expect(missing.rules.active == [Self.indent] && missing.rules.applicable.isEmpty)
                guard case .unmeasured(let reasons) = missing.verdict else {
                    Issue.record("an engine without a driver was measured")
                    return
                }
                #expect(reasons == [.init(code: "missing-driver", detail: "no driver registered for format")])
                #expect(await execution.measure(subject, profile: profile, engines: [Self.lint]).map(\.engine) == [Self.lint])
            }

            @Test(.hang, arguments: ["/shop", "/shop/"])
            func `what an engine says of a control file is evidence, and never of the source`(root: Swift.String) async throws {
                let coverage = Lint.Check.Rule.Coverage.measured
                let execution = try Lint.Check.Execution(drivers: [
                    Self.driver { subject in
                        Self.measurement(
                            subject,
                            active: [Self.length, Self.order],
                            applicable: [Self.length, Self.order],
                            files: [Self.a, Self.long],
                            observations: [
                                .init(file: Self.a, rule: Self.length, applicable: true, coverage: coverage),
                                .init(file: Self.a, rule: Self.order, applicable: false, coverage: coverage),
                                .init(file: Self.long, rule: Self.order, applicable: true, coverage: coverage),
                            ],
                            suppressions: [Self.finding(Self.a), Self.finding(Self.long)],
                            repairs: [Self.a, Self.long].map { .init(file: $0, rule: Self.length, disposition: .refused(Self.reason)) },
                            verdict: .findings([Self.finding(Self.long), Self.finding(Self.a), Self.finding(nil), Self.finding("/shop/Short.swift", Self.order)])
                        )
                    }
                ])
                let subject = Self.subject(Self.sources + Self.controls, root: root)
                let measured = try #require(await execution.measure(subject, profile: Self.profile(Self.engine(Self.lint, rules: [Self.length]))).first)
                #expect(measured.files == [Self.a])
                #expect(measured.observations.map(\.file) == [Self.a, Self.a])
                #expect(measured.rules.active == [Self.length, Self.order] && measured.rules.applicable == [Self.length])
                #expect(measured.suppressions == [Self.finding(Self.a)])
                #expect(measured.repairs.map(\.file) == [Self.a])
                #expect(Self.findings(measured) == [Self.finding(Self.a), Self.finding(nil)])
                #expect(measured.controls.map(\.identity) == ["control Long.swift", "control Short.swift"])
                #expect(measured.controls.map(\.actualFindings) == [1, 0])
                #expect(measured.controls.map { Self.reasons($0.verdict) } == [[], []])
            }

            @Test(.hang)
            func `a measurement without observations keeps the rules it applied, and only control findings leave it clean`() async throws {
                let execution = try Lint.Check.Execution(drivers: [
                    Self.driver { Self.measurement($0, verdict: .findings([Self.finding(Self.long), Self.finding(Self.long)])) }
                ])
                let profile = Self.profile(Self.engine(Self.lint, rules: [Self.length]))
                let measured = try #require(await execution.measure(Self.subject(Self.sources + Self.controls), profile: profile).first)
                #expect(measured.rules.applicable == [Self.length])
                #expect(Self.findings(measured) == [])
                #expect(
                    Self.reasons(measured.controls[0].verdict)
                        == [.init(code: "control-failed", detail: "control Long.swift: expected 1 length findings, found 2")]
                )
                let plain = try #require(await execution.measure(Self.subject(Self.sources), profile: profile).first)
                #expect(Self.findings(plain)?.count == 2 && plain.controls.isEmpty && plain.files == [Self.a, Self.long])
            }

            @Test(.hang)
            func `a clean engine finds nothing in its controls either`() async throws {
                let execution = try Lint.Check.Execution(drivers: [Self.driver { Self.measurement($0, verdict: .clean) }])
                let profile = Self.profile(Self.engine(Self.lint, rules: [Self.length]))
                let measured = try #require(await execution.measure(Self.subject(Self.controls), profile: profile).first)
                #expect(Self.findings(measured) == [])
                #expect(
                    measured.controls.map { Self.reasons($0.verdict)?.map(\.detail) }
                        == [["control Long.swift: expected 1 length findings, found 0"], []]
                )
            }

            @Test(.hang)
            func `an engine that did not measure leaves its controls unmeasured, with its reasons`() async throws {
                let profile = Self.profile(Self.engine(Self.lint, rules: [Self.length]))
                let subject = Self.subject(Self.controls)
                func evidence(_ verdict: Lint.Check.Measurement.Verdict) async throws -> [[Lint.Check.Reason]] {
                    let execution = try Lint.Check.Execution(drivers: [Self.driver { Self.measurement($0, verdict: verdict) }])
                    let measured = try #require(await execution.measure(subject, profile: profile).first)
                    #expect(Self.findings(measured) == nil)
                    #expect(measured.controls.map(\.actualFindings) == [0, 0])
                    return measured.controls.map { if case .unmeasured(let reasons) = $0.verdict { reasons } else { [] } }
                }
                #expect(try await evidence(.unmeasured([Self.reason])) == [[Self.reason], [Self.reason]])
                #expect(
                    try await evidence(.notRequested)
                        == ["Long", "Short"].map { [.init(code: "control-not-requested", detail: "control \($0).swift")] }
                )
            }

            static func edit(_ path: Swift.String, expected: Swift.String = "00") -> Lint.Check.Repair.Proposal.Edit {
                .init(path: path, expected: expected, replacement: bytes)
            }

            static func planned(
                _ proposal: Lint.Check.Repair.Proposal,
                root: Swift.String = "/shop",
                rules: [Lint.Check.Rule.ID] = [Self.length],
                measure: @escaping @Sendable (Lint.Check.Subject) -> Lint.Check.Measurement = {
                    Self.measurement($0, verdict: .findings([Self.finding(Self.a), Self.finding("/shop/B.swift"), Self.finding(nil)]))
                }
            ) async throws -> Lint.Check.Measurement {
                let execution = try Lint.Check.Execution(drivers: [driver(proposal: proposal, measure: measure)])
                let subject = subject(sources + controls, root: root)
                return try #require(await execution.plan(subject, profile: profile(engine(lint, rules: rules))).first)
            }

            @Test(.hang, arguments: ["/shop", "/shop/"])
            func `a proposed edit becomes a repair where the file is still the one that was read`(root: Swift.String) async throws {
                let measured = try await Self.planned(
                    .init(
                        edits: [Self.edit(Self.a), Self.edit("/shop/B.swift", expected: "11"), Self.edit(Self.long), Self.edit("/shop/New.swift"), Self.edit("/other/C.swift")],
                        refusals: [Self.reason]
                    ),
                    root: root
                )
                let stale = { (path: Swift.String) in
                    Lint.Check.Repair.Evidence(
                        file: path,
                        rule: Self.length,
                        disposition: .refused(.init(code: "stale-repair-evidence", detail: path))
                    )
                }
                #expect(
                    Swift.Set(measured.repairs) == [
                        .init(file: Self.a, rule: Self.length, disposition: .edits([.rewrite(path: Self.a, contents: "hi")])),
                        stale("/shop/B.swift"),
                        stale("/other/C.swift"),
                        .init(file: root, rule: Self.length, disposition: .refused(Self.reason)),
                    ]
                )
                #expect(measured.repairs.count == 4)
                #expect(Self.findings(measured)?.map(\.repair) == [.automatic, .guarded, .guarded])
                #expect(measured.files == [Self.a] && measured.rules.active == [Self.length] && measured.controls.count == 2)
            }

            @Test(.hang)
            func `an engine is asked for repairs only for findings of its one rule that have none`() async throws {
                let proposal = Lint.Check.Repair.Proposal(edits: [Self.edit(Self.a)])
                #expect(try await Self.planned(proposal, rules: [Self.length, Self.order]).repairs.isEmpty)
                #expect(try await Self.planned(proposal) { Self.measurement($0, verdict: .clean) }.repairs.isEmpty)
                let held = Lint.Check.Repair.Evidence(file: Self.a, rule: Self.length, disposition: .refused(Self.reason))
                let kept = try await Self.planned(proposal) { Self.measurement($0, repairs: [held], verdict: .findings([Self.finding(Self.a)])) }
                #expect(kept.repairs == [held])
            }

            @Test(.hang)
            func `only the engines that were asked are planned`() async throws {
                let execution = try Lint.Check.Execution(drivers: [])
                let profile = Self.profile(Self.engine(Self.lint, rules: [Self.length]), Self.engine(Self.format, rules: [Self.indent]))
                #expect(await execution.plan(Self.subject(Self.sources), profile: profile, engines: [Self.format]).map(\.engine) == [Self.format])
                #expect(await execution.plan(Self.subject(Self.sources), profile: profile).map(\.engine) == [Self.format, Self.lint])
            }

            @Test(.hang)
            func `an engine without a driver names only the kinds of file that are there`() async throws {
                let execution = try Lint.Check.Execution(drivers: [])
                let profile = Self.profile(Self.engine(Self.format, [.configuration, .swift], rules: [Self.indent]))
                #expect(await execution.measure(Self.subject([Self.artifact("A.swift")]), profile: profile).map(\.files) == [["A.swift"]])
            }
        }
    }
#endif
