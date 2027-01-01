#if Check
    import Git
    import Lint_Check
    import Lint_Check_Report
    import Testing

    extension Lint.Check.Report.Complete {
        @Suite struct Test {
            typealias Fixture = Lint.Check.Report.Fixture

            static func coverage(_ text: Swift.String) -> Lint.Check.Report.Complete.Error { .coverage("shop: " + text) }

            static let unapplicable = coverage("a repair has no applicable file and rule")
            static let suppressed = coverage("a suppression has no applicable file and rule, or no message")
            static let unlike = coverage("the applicable rules differ from the observations")
            static let unobserved = coverage("a file and rule pair has no observation")
            static let repeated = coverage("an observation repeats")
            static let unclean = coverage("a clean verdict whose repairs differ from its suppressions")
            static let unfounded = coverage(
                "a findings verdict that is empty, repeats a finding, names a file and rule not applicable, or whose repairs differ from its findings"
            )

            @Test(arguments: accepted)
            func `a report that holds all it was committed to is complete`(one: Case) {
                #expect(one.fault == nil)
            }

            static let accepted: [Case] = [
                .init("the plain report", nil) { _ in },
                .init("a root that ends in a slash", nil) {
                    let subject = Fixture.subject(Fixture.shop.artifacts, root: "/shop/")
                    $0.subjects = [subject]
                    $0.measurements = [Fixture.measurement(subject: subject)]
                },
                .init("a measured rule without controls, of an engine whose controls are elsewhere", nil) {
                    $0.engines[0] = .init(id: Fixture.lint, artifactKinds: [.swift], controlPolicy: .transitionalExternal)
                    $0.rules[1] = .init(id: Fixture.order, controls: [])
                    $0.controls = Array(Fixture.controls.prefix(2))
                    $0.measurements = [Fixture.measurement(controls: $0.controls)]
                },
                .init("a control that found another number, and says why", nil) {
                    $0.controls[0] = Fixture.proof("long line", Fixture.length, .findings(2), actual: 1, .findings([Fixture.reason]))
                    $0.measurements = [Fixture.measurement(controls: $0.controls)]
                },
                .init("a finding with its repair", nil) {
                    $0.measurements = [Fixture.measurement(repairs: [Fixture.repair()], verdict: .findings([Fixture.finding()]))]
                },
                .init("a suppressed finding with its repair, beside another", nil) {
                    $0.measurements = [
                        Fixture.measurement(
                            suppressions: [Fixture.finding(Fixture.b)],
                            repairs: [Fixture.repair(), Fixture.repair(Fixture.b)],
                            verdict: .findings([Fixture.finding()])
                        )
                    ]
                },
                .init("a suppressed finding alone", nil) {
                    $0.measurements = [Fixture.measurement(suppressions: [Fixture.finding()], repairs: [Fixture.repair()])]
                },
                .init("a configuration that differs, and says why", nil) {
                    $0.artifacts = [Fixture.evidence(.findings([Fixture.reason]), actual: "23")]
                },
                .init("a subject whose files no engine measures", nil) {
                    let policies = Fixture.subject([Fixture.generated()], identity: "policies", root: "/policies")
                    $0.subjects.append(policies)
                    $0.predicateRequirements.append(.init(subject: "policies", artifacts: ["lint.yml"], predicates: [Fixture.settings]))
                    $0.artifacts.append(Fixture.evidence(.clean, subject: "policies"))
                },
                .init("a control of a rule that no engine measures, held by an artifact", nil) {
                    $0.rules[2] = .init(id: Fixture.settings, controls: ["bad settings"])
                    $0.subjects = [
                        Fixture.subject(Fixture.shop.artifacts + [Fixture.control("bad settings", Fixture.settings, .clean, at: "Tests/Bad.swift")])
                    ]
                    $0.measurements = [Fixture.measurement(subject: $0.subjects[0])]
                    $0.controls.append(Fixture.proof("bad settings", Fixture.settings, .clean, actual: 0))
                },
            ]

            @Test(arguments: uncommitted)
            func `a commitment that contradicts itself is refused`(one: Case) {
                #expect(one.fault == one.error)
            }

            static let uncommitted: [Case] = [
                .init("part of a workspace", .partial) { $0.scope = .partial },
                .init("an open reference", .references) { $0.references = [Fixture.reason] },
                .init("another commitment than expected", .commitment) {
                    $0.expected = .init(subjects: [], engines: [], rules: [], requirements: [], predicates: [], predicateRequirements: [])
                },
                .init("no subject", .subjects) { $0.subjects = [] },
                .init("a subject twice", .subjects) { $0.subjects.append(Fixture.shop) },
                .init("another subject than committed", .subjects) { $0.reported = [] },
                .init("an engine twice", .commitment) { $0.engines.append($0.engines[0]) },
                .init("an engine that reads nothing", .commitment) { $0.engines[1] = .init(id: Fixture.policy, artifactKinds: []) },
                .init("an engine that names a kind twice", .commitment) {
                    $0.engines[1] = .init(id: Fixture.policy, artifactKinds: [.configuration, .configuration])
                },
                .init("an engine that nothing uses", .commitment) { $0.engines.append(.init(id: .init("idle"), artifactKinds: [.swift])) },
                .init("a rule twice", .commitment) { $0.rules.append($0.rules[2]) },
                .init("a rule of an unknown engine", .commitment) {
                    $0.rules.append(.init(id: .init(engine: .init("other"), token: "x"), controls: []))
                },
                .init("a rule that nothing uses", .commitment) {
                    $0.rules.append(.init(id: .init(engine: Fixture.policy, token: "idle"), controls: []))
                },
                .init("a control without a name", .commitment) {
                    $0.rules[1] = .init(id: Fixture.order, controls: [""])
                    $0.controls[2] = Fixture.proof("", Fixture.order, .findings(1), actual: 1)
                    $0.measurements = [Fixture.measurement(controls: $0.controls)]
                },
                .init("a measured rule without controls", .commitment) { $0.rules[1] = .init(id: Fixture.order, controls: []) },
                .init("a control twice in one rule", .commitment) { $0.rules[1] = .init(id: Fixture.order, controls: ["unordered", "unordered"]) },
                .init("a control in two rules", .commitment) { $0.rules[1] = .init(id: Fixture.order, controls: ["unordered", "long line"]) },
                .init("a predicate twice", .commitment) { $0.predicates.append($0.predicates[0]) },
                .init("a predicate that reads nothing", .commitment) { $0.predicates[0] = .init(id: Fixture.settings, artifactKinds: []) },
                .init("a predicate that names a kind twice", .commitment) {
                    $0.predicates[0] = .init(id: Fixture.settings, artifactKinds: [.configuration, .configuration])
                },
                .init("a predicate that is no rule", .commitment) {
                    $0.predicates.append(.init(id: .init(engine: Fixture.policy, token: "x"), artifactKinds: [.swift]))
                },
                .init("a predicate that nothing asks for", .commitment) {
                    $0.predicates.append(.init(id: Fixture.order, artifactKinds: [.swift]))
                },
                .init("a requirement twice", .commitment) { $0.requirements.append($0.requirements[0]) },
                .init("a requirement of an unknown subject", .commitment) {
                    $0.requirements.append(.init(subject: "other", engine: Fixture.lint, artifacts: ["Sources/A.swift"], rules: [Fixture.length]))
                },
                .init("a requirement of an unknown engine", .commitment) {
                    $0.requirements.append(
                        .init(subject: "shop", engine: .init("other"), artifacts: ["Sources/A.swift"], rules: [.init(engine: .init("other"), token: "x")])
                    )
                },
                .init("a requirement without files", .commitment) {
                    $0.requirements[0] = .init(subject: "shop", engine: Fixture.lint, artifacts: [], rules: [Fixture.length, Fixture.order])
                    $0.measurements = [Fixture.measurement(applicable: [], files: [], observations: [])]
                },
                .init("a requirement that names a file twice", .commitment) {
                    $0.requirements[0] = .init(
                        subject: "shop",
                        engine: Fixture.lint,
                        artifacts: ["Sources/A.swift", "Sources/A.swift", "Sources/B.swift"],
                        rules: [Fixture.length, Fixture.order]
                    )
                },
                .init("a requirement without rules", .commitment) {
                    $0.requirements.append(.init(subject: "shop", engine: Fixture.policy, artifacts: ["lint.yml"], rules: []))
                },
                .init("a requirement that names a rule twice", .commitment) {
                    $0.requirements[0] = .init(
                        subject: "shop",
                        engine: Fixture.lint,
                        artifacts: ["Sources/A.swift", "Sources/B.swift"],
                        rules: [Fixture.length, Fixture.length, Fixture.order]
                    )
                },
                .init("a requirement that names a rule of another engine", .commitment) {
                    $0.requirements.append(.init(subject: "shop", engine: Fixture.policy, artifacts: ["lint.yml"], rules: [Fixture.length]))
                },
                .init("a requirement of an unknown rule", .commitment) {
                    $0.requirements[0] = .init(
                        subject: "shop",
                        engine: Fixture.lint,
                        artifacts: ["Sources/A.swift", "Sources/B.swift"],
                        rules: [Fixture.length, Fixture.order, .init(engine: Fixture.lint, token: "x")]
                    )
                },
                .init("a requirement of an unknown file", .commitment) {
                    $0.requirements[0] = .init(
                        subject: "shop",
                        engine: Fixture.lint,
                        artifacts: ["Sources/A.swift", "Sources/C.swift"],
                        rules: [Fixture.length, Fixture.order]
                    )
                },
                .init("a requirement of a file that its engine does not read", .commitment) {
                    $0.requirements[0] = .init(
                        subject: "shop",
                        engine: Fixture.lint,
                        artifacts: ["Sources/A.swift", "lint.yml"],
                        rules: [Fixture.length, Fixture.order]
                    )
                },
                .init("a predicate asked of an unknown subject", .commitment) {
                    $0.predicateRequirements.append(.init(subject: "other", artifacts: ["lint.yml"], predicates: [Fixture.settings]))
                },
                .init("a predicate asked of no file", .commitment) {
                    $0.predicateRequirements.append(.init(subject: "shop", artifacts: [], predicates: [Fixture.settings]))
                },
                .init("a predicate asked of a file twice", .commitment) {
                    $0.predicateRequirements[0] = .init(subject: "shop", artifacts: ["lint.yml", "lint.yml"], predicates: [Fixture.settings])
                },
                .init("a file asked twice for one predicate", .commitment) { $0.predicateRequirements.append($0.predicateRequirements[0]) },
                .init("no predicate asked of a file", .commitment) {
                    $0.predicateRequirements.append(.init(subject: "shop", artifacts: ["Sources/A.swift"], predicates: []))
                },
                .init("one predicate asked twice of a file", .commitment) {
                    $0.predicateRequirements[0] = .init(subject: "shop", artifacts: ["lint.yml"], predicates: [Fixture.settings, Fixture.settings])
                },
                .init("an unknown predicate asked of a file", .commitment) {
                    $0.predicateRequirements[0] = .init(subject: "shop", artifacts: ["lint.yml"], predicates: [Fixture.settings, Fixture.order])
                },
                .init("a predicate asked of an unknown file", .commitment) {
                    $0.predicateRequirements.append(.init(subject: "shop", artifacts: ["other.yml"], predicates: [Fixture.settings]))
                },
                .init("a predicate asked of a file that it does not read", .commitment) {
                    $0.predicateRequirements.append(.init(subject: "shop", artifacts: ["Sources/A.swift"], predicates: [Fixture.settings]))
                },
                .init("one control in two files", .commitment) {
                    $0.subjects = [Fixture.subject(Fixture.shop.artifacts + [Fixture.control("long line", at: "Tests/Longer.swift")])]
                    $0.measurements = [Fixture.measurement(subject: $0.subjects[0])]
                },
                .init("a control file of no committed control", .commitment) {
                    $0.subjects = [Fixture.subject(Fixture.shop.artifacts + [Fixture.control("other", at: "Tests/Other.swift")])]
                    $0.measurements = [Fixture.measurement(subject: $0.subjects[0])]
                },
                .init("a control file that names another rule than committed", .commitment) {
                    $0.subjects = [Fixture.subject(Fixture.sources + [Fixture.generated(), Fixture.control("long line", Fixture.order)])]
                    $0.measurements = [Fixture.measurement(subject: $0.subjects[0])]
                },
                .init("a control of a rule that no engine measures, and no file", .commitment) {
                    $0.rules[2] = .init(id: Fixture.settings, controls: ["bad settings"])
                    $0.controls.append(Fixture.proof("bad settings", Fixture.settings, .clean, actual: 0))
                },
                .init("a control that expects no findings, as findings", .commitment) {
                    $0.controls[2] = Fixture.proof("unordered", Fixture.order, .findings(0), actual: 0)
                    $0.measurements = [Fixture.measurement(controls: $0.controls)]
                },
            ]

            @Test(arguments: unproven)
            func `a control without its evidence is refused`(one: Case) {
                #expect(one.fault == one.error)
            }

            static func proven(_ index: Swift.Int, _ proof: Lint.Check.Rule.Control.Evidence) -> @Sendable (inout Fixture) -> Swift.Void {
                { fixture in
                    fixture.controls[index] = proof
                    fixture.measurements = [Fixture.measurement(controls: fixture.controls)]
                }
            }

            static func transported(_ controls: [Lint.Check.Rule.Control.Evidence]) -> @Sendable (inout Fixture) -> Swift.Void {
                { $0.measurements = [Fixture.measurement(controls: controls)] }
            }

            static let unproven: [Case] = [
                .init("one is missing", .coverage("control evidence")) { $0.controls.removeLast() },
                .init("one is there twice", .coverage("control evidence")) { $0.controls[1] = $0.controls[0] },
                .init("one of another rule", .coverage("control evidence")) {
                    $0.controls[2] = Fixture.proof("unordered", Fixture.length, .findings(1), actual: 1)
                },
                .init("the measurement lacks one", .coverage("transported control evidence"), transported([Fixture.controls[0], Fixture.controls[1]])),
                .init("the measurement holds an unknown one", .coverage("transported control evidence")) {
                    $0.measurements = [Fixture.measurement(controls: Fixture.controls + [Fixture.proof("other", Fixture.order, .clean, actual: 0)])]
                },
                .init(
                    "the measurement holds one twice",
                    .coverage("transported control evidence"),
                    transported(Fixture.controls + [Fixture.controls[0]])
                ),
                .init(
                    "the measurement holds another expectation",
                    .coverage("transported control evidence"),
                    transported([Fixture.proof("long line", Fixture.length, .clean, actual: 2)] + Fixture.controls.dropFirst())
                ),
                .init(
                    "the measurement holds another count",
                    .coverage("transported control evidence"),
                    transported([Fixture.proof("long line", Fixture.length, .findings(2), actual: 1)] + Fixture.controls.dropFirst())
                ),
                .init(
                    "the measurement holds another verdict",
                    .coverage("transported control evidence"),
                    transported([Fixture.proof("long line", Fixture.length, .findings(2), actual: 2, .findings([Fixture.reason]))] + Fixture.controls.dropFirst())
                ),
                .init("the measurement gives another reason", .coverage("transported control evidence")) {
                    $0.controls[0] = Fixture.proof("long line", Fixture.length, .findings(2), actual: 1, .findings([Fixture.reason]))
                    let other = Lint.Check.Reason(code: "other", detail: "detail")
                    let changed = Fixture.proof("long line", Fixture.length, .findings(2), actual: 1, .findings([other]))
                    $0.measurements = [Fixture.measurement(controls: [changed] + Fixture.controls.dropFirst())]
                },
                .init("the measurement gives another reason for no measure", .coverage("transported control evidence")) {
                    $0.controls[0] = Fixture.proof("long line", Fixture.length, .findings(2), actual: 0, .unmeasured([Fixture.reason]))
                    let changed = Fixture.proof("long line", Fixture.length, .findings(2), actual: 0, .unmeasured([]))
                    $0.measurements = [Fixture.measurement(controls: [changed] + Fixture.controls.dropFirst())]
                },
                .init("another expectation than its file", .coverage("long line"), proven(0, Fixture.proof("long line", Fixture.length, .findings(1), actual: 1))),
                .init("a count below zero", .coverage("short line"), proven(1, Fixture.proof("short line", Fixture.length, .clean, actual: -1, .findings([Fixture.reason])))),
                .init("clean with another count", .coverage("long line"), proven(0, Fixture.proof("long line", Fixture.length, .findings(2), actual: 1))),
                .init(
                    "findings with the count that was expected",
                    .coverage("short line"),
                    proven(1, Fixture.proof("short line", Fixture.length, .clean, actual: 0, .findings([Fixture.reason])))
                ),
                .init("findings without a reason", .coverage("long line"), proven(0, Fixture.proof("long line", Fixture.length, .findings(2), actual: 1, .findings([])))),
                .init(
                    "unmeasured",
                    .coverage("unordered"),
                    proven(2, Fixture.proof("unordered", Fixture.order, .findings(1), actual: 0, .unmeasured([Fixture.reason])))
                ),
            ]

            @Test(arguments: misplaced)
            func `a file that is not accounted for is refused`(one: Case) {
                #expect(one.fault == one.error)
            }

            static func held(_ artifacts: [Lint.Check.Artifact]) -> @Sendable (inout Fixture) -> Swift.Void {
                { fixture in
                    fixture.subjects = [Fixture.subject(artifacts)]
                    fixture.measurements = [Fixture.measurement(subject: fixture.subjects[0])]
                    fixture.artifacts = artifacts.filter { $0.kind == .configuration }.map { Fixture.evidence(.clean, artifact: $0) }
                }
            }

            static func configured(_ artifact: Lint.Check.Artifact) -> @Sendable (inout Fixture) -> Swift.Void {
                held(Fixture.sources + [Fixture.control("long line"), artifact])
            }

            static let misplaced: [Case] = [
                .init("a subject without files", .artifacts("empty")) { fixture in
                    fixture.subjects.append(Fixture.subject([], identity: "empty"))
                },
                .init("a file twice", .artifacts("shop"), held(Fixture.shop.artifacts + [Fixture.artifact("Sources/A.swift")])),
                .init(
                    "a file without a digest",
                    .artifacts("shop"),
                    held([Fixture.artifact("Sources/A.swift"), Fixture.artifact("Sources/B.swift", digest: ""), Fixture.control("long line"), Fixture.generated()])
                ),
                .init(
                    "a generated policy that someone wrote",
                    .artifacts("shop"),
                    configured(Fixture.artifact("lint.yml", kind: .configuration, purpose: .generatedPolicy))
                ),
                .init("a generated file of an unknown owner", .artifacts("shop"), configured(Fixture.generated(owner: "other"))),
                .init("a generated file without an input", .artifacts("shop"), configured(Fixture.generated(input: ""))),
                .init("a generated file without a revision", .artifacts("shop"), configured(Fixture.generated(revision: ""))),
                .init("a generated file without the digest of its input", .artifacts("shop"), configured(Fixture.generated(digest: ""))),
                .init("a file that nothing reads", .artifacts("shop"), held(Fixture.shop.artifacts + [Fixture.artifact("Sources/C.swift")])),
                .init("a configuration without evidence", .artifacts("shop")) { $0.artifacts = [] },
                .init("a configuration with evidence twice", .artifacts("shop")) { $0.artifacts.append($0.artifacts[0]) },
                .init("evidence of another file", .artifacts("shop")) {
                    $0.artifacts = [Fixture.evidence(.clean, artifact: Fixture.generated(revision: "2"))]
                },
                .init("evidence that was not measured", .artifacts("shop")) { $0.artifacts = [Fixture.evidence(.unmeasured([Fixture.reason]))] },
                .init("clean evidence of a difference", .artifacts("shop")) { $0.artifacts = [Fixture.evidence(.clean, actual: "23")] },
                .init("findings without a difference", .artifacts("shop")) { $0.artifacts = [Fixture.evidence(.findings([Fixture.reason]))] },
                .init("findings without a reason", .artifacts("shop")) { $0.artifacts = [Fixture.evidence(.findings([]), actual: "23")] },
                .init("evidence that nobody asked for", .artifacts("unexpected evidence")) {
                    $0.artifacts.append(Fixture.evidence(.clean, predicate: Fixture.length))
                },
            ]

            @Test(arguments: unmeasured)
            func `a measurement that differs from what was committed is refused`(one: Case) {
                #expect(one.fault == one.error)
            }

            static func measured(_ measurement: Lint.Check.Measurement) -> @Sendable (inout Fixture) -> Swift.Void {
                { $0.measurements = [measurement] }
            }

            static let unmeasured: [Case] = [
                .init("no measurement", .engines("shop")) {
                    $0.engines[0] = .init(id: Fixture.lint, artifactKinds: [.swift], controlPolicy: .transitionalExternal)
                    $0.rules[0] = .init(id: Fixture.length, controls: [])
                    $0.rules[1] = .init(id: Fixture.order, controls: [])
                    $0.subjects = [Fixture.subject(Fixture.sources + [Fixture.generated()])]
                    $0.controls = []
                    $0.measurements = []
                },
                .init("a measurement of another engine in the place of one", .engines("shop"), measured(Fixture.measurement(engine: Fixture.policy))),
                .init("two measurements", .engines("shop")) { $0.measurements.append($0.measurements[0]) },
                .init("a measurement of an engine that was not asked", .engines("shop")) {
                    $0.measurements.append(
                        Fixture.measurement(engine: Fixture.policy, active: [], applicable: [], files: [], observations: [], controls: [])
                    )
                },
                .init("a measurement of a subject that was not asked", .engines("unexpected measurement")) {
                    $0.measurements.append(Fixture.measurement(subject: Fixture.subject([], identity: "other")))
                },
                .init(
                    "another subject",
                    coverage("the measurement names another subject than the commitment"),
                    measured(Fixture.measurement(subject: Fixture.subject(Fixture.sources)))
                ),
                .init(
                    "other files",
                    coverage("the files measured for lint differ from the files committed"),
                    measured(Fixture.measurement(files: [Fixture.a]))
                ),
                .init(
                    "other rules",
                    coverage("the rules active for lint differ from the rules committed"),
                    measured(Fixture.measurement(active: [Fixture.length]))
                ),
                .init(
                    "a rule twice",
                    coverage("the rules active for lint differ from the rules committed"),
                    measured(Fixture.measurement(active: [Fixture.length, Fixture.order, Fixture.order]))
                ),
                .init("an observation too few", unobserved, measured(Fixture.measurement(observations: Array(Fixture.observations.dropLast())))),
                .init(
                    "an observation of another file",
                    coverage("an observation names another file or rule"),
                    measured(Fixture.measurement(observations: Fixture.observations + [Fixture.observation("/shop/C.swift", Fixture.length)]))
                ),
                .init("an observation twice", repeated, measured(Fixture.measurement(observations: Fixture.observations + [Fixture.observations[0]]))),
                .init(
                    "an observation twice in the place of another",
                    repeated,
                    measured(Fixture.measurement(observations: Array(Fixture.observations.prefix(3)) + [Fixture.observations[0]]))
                ),
                .init(
                    "an observation of another file in the place of one",
                    unobserved,
                    measured(Fixture.measurement(observations: Array(Fixture.observations.prefix(3)) + [Fixture.observation("/shop/C.swift", Fixture.length)]))
                ),
                .init(
                    "a file that was not measured",
                    coverage("a file and rule pair was not measured"),
                    measured(
                        Fixture.measurement(
                            observations: Array(Fixture.observations.prefix(3))
                                + [Fixture.observation(Fixture.b, Fixture.order, coverage: .unmeasured(Fixture.reason))]
                        )
                    )
                ),
                .init("a rule applied that is not named", unlike, measured(Fixture.measurement(applicable: [Fixture.length]))),
                .init("an applied rule named twice", unlike, measured(Fixture.measurement(applicable: [Fixture.length, Fixture.order, Fixture.order]))),
                .init(
                    "a suppression where the rule does not apply",
                    suppressed,
                    measured(Fixture.measurement(suppressions: [Fixture.finding(Fixture.b, Fixture.order)], repairs: [Fixture.repair()]))
                ),
                .init("a suppression without a file", suppressed, measured(Fixture.measurement(suppressions: [Fixture.finding(nil)]))),
                .init("a finding without a file", unfounded, measured(Fixture.measurement(verdict: .findings([Fixture.finding(nil)])))),
                .init(
                    "a suppression without a message",
                    suppressed,
                    measured(Fixture.measurement(suppressions: [Fixture.finding(message: "")], repairs: [Fixture.repair()]))
                ),
                .init(
                    "a suppression twice",
                    coverage("two suppressions have the same identity"),
                    measured(Fixture.measurement(suppressions: [Fixture.finding(), Fixture.finding()], repairs: [Fixture.repair()]))
                ),
                .init("a repair where the rule does not apply", unapplicable, measured(Fixture.measurement(repairs: [Fixture.repair(Fixture.b, Fixture.order)]))),
                .init(
                    "a repair twice",
                    coverage("two repairs have the same file and rule"),
                    measured(Fixture.measurement(repairs: [Fixture.repair(), Fixture.repair()], verdict: .findings([Fixture.finding()])))
                ),
                .init("a clean verdict with a repair", unclean, measured(Fixture.measurement(repairs: [Fixture.repair()]))),
                .init("a suppression without its repair", unclean, measured(Fixture.measurement(suppressions: [Fixture.finding()]))),
                .init("findings of nothing", unfounded, measured(Fixture.measurement(verdict: .findings([])))),
                .init(
                    "a finding twice",
                    unfounded,
                    measured(Fixture.measurement(repairs: [Fixture.repair()], verdict: .findings([Fixture.finding(), Fixture.finding()])))
                ),
                .init(
                    "a finding where the rule does not apply",
                    unfounded,
                    measured(Fixture.measurement(verdict: .findings([Fixture.finding(Fixture.b, Fixture.order)])))
                ),
                .init(
                    "a finding without a message",
                    unfounded,
                    measured(Fixture.measurement(repairs: [Fixture.repair()], verdict: .findings([Fixture.finding(message: "")])))
                ),
                .init("a finding without its repair", unfounded, measured(Fixture.measurement(verdict: .findings([Fixture.finding()])))),
                .init(
                    "unmeasured without a reason",
                    coverage("an unmeasured verdict with no reason or an empty reason"),
                    measured(Fixture.measurement(verdict: .unmeasured([])))
                ),
                .init(
                    "unmeasured with a reason without a code",
                    coverage("an unmeasured verdict with no reason or an empty reason"),
                    measured(Fixture.measurement(verdict: .unmeasured([.init(code: "", detail: "detail")])))
                ),
                .init(
                    "unmeasured with a reason without a detail",
                    coverage("an unmeasured verdict with no reason or an empty reason"),
                    measured(Fixture.measurement(verdict: .unmeasured([.init(code: "code", detail: "")])))
                ),
                .init("unmeasured with a reason", coverage("an unmeasured verdict"), measured(Fixture.measurement(verdict: .unmeasured([Fixture.reason])))),
                .init("not requested", coverage("a verdict that was not requested"), measured(Fixture.measurement(verdict: .notRequested))),
            ]

            @Test func `two findings that differ in one part only are two`() {
                let first = Fixture.finding()
                for second in [Fixture.finding(line: 4), Fixture.finding(message: "far too long"), Fixture.finding(Fixture.b), Fixture.finding(Fixture.a, Fixture.order)] {
                    var fixture = Fixture()
                    let repairs = Swift.Set([first, second].map { Fixture.repair($0.diagnostic.location.file.id, $0.rule) })
                    fixture.measurements = [Fixture.measurement(repairs: Array(repairs), verdict: .findings([first, second]))]
                    #expect(fixture.fault == nil)
                }
            }
        }
    }
#endif
