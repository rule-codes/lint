#if Check
    import Git
    import Lint_Check
    import Lint_Check_Report
    import Version

    extension Lint.Check.Report {
        struct Fixture: Sendable {
            var scope = Scope.workspace
            var references: [Lint.Check.Reason] = []
            var subjects = [Self.shop]
            var engines = [
                Commitment.Engine(id: Self.lint, artifactKinds: [.swift]),
                Commitment.Engine(id: Self.policy, artifactKinds: [.configuration]),
            ]
            var rules = [
                Commitment.Rule(id: Self.length, controls: ["long line", "short line"]),
                Commitment.Rule(id: Self.order, controls: ["unordered"]),
                Commitment.Rule(id: Self.settings, controls: []),
            ]
            var requirements = [
                Commitment.Requirement(
                    subject: "shop",
                    engine: Self.lint,
                    artifacts: ["Sources/A.swift", "Sources/B.swift"],
                    rules: [Self.length, Self.order]
                )
            ]
            var predicates = [Commitment.Predicate(id: Self.settings, artifactKinds: [.configuration])]
            var predicateRequirements = [
                Commitment.Predicate.Requirement(subject: "shop", artifacts: ["lint.yml"], predicates: [Self.settings])
            ]
            var measurements = [Self.measurement()]
            var artifacts = [Self.evidence(.clean)]
            var controls = Self.controls
            var expected: Commitment?
            var reported: [Lint.Check.Subject]?
        }
    }

    extension Lint.Check.Report.Fixture {
        static let lint = Lint.Check.Engine.ID("lint")
        static let policy = Lint.Check.Engine.ID("policy")
        static let length = Lint.Check.Rule.ID(engine: lint, token: "length")
        static let order = Lint.Check.Rule.ID(engine: lint, token: "order")
        static let settings = Lint.Check.Rule.ID(engine: policy, token: "settings")
        static let reason = Lint.Check.Reason(code: "code", detail: "detail")
        static let a = "/shop/Sources/A.swift"
        static let b = "/shop/Sources/B.swift"

        static func artifact(
            _ path: Git.Path,
            kind: Lint.Check.Artifact.Kind = .swift,
            purpose: Lint.Check.Artifact.Purpose = .governedSource,
            provenance: Lint.Check.Artifact.Provenance = .authored,
            digest: Swift.String = "00"
        ) -> Lint.Check.Artifact {
            .init(path: path, kind: kind, purpose: purpose, provenance: provenance, digest: .init(digest))
        }

        static func generated(
            owner: Swift.String = "shop",
            input: Swift.String = "policy",
            revision: Swift.String = "1",
            digest: Swift.String = "11"
        ) -> Lint.Check.Artifact {
            artifact(
                "lint.yml",
                kind: .configuration,
                purpose: .generatedPolicy,
                provenance: .generated(.init(owner: .init(owner), input: input, revision: .init(revision), digest: .init(digest)))
            )
        }

        static func control(
            _ identity: Swift.String,
            _ rule: Lint.Check.Rule.ID = Self.length,
            _ expectation: Lint.Rule.Control.Expectation = .findings(2),
            at path: Git.Path = "Tests/Long.swift"
        ) -> Lint.Check.Artifact {
            artifact(path, purpose: .control(.init(identity: identity, predicate: rule, expectation: expectation)))
        }

        static let sources = [artifact("Sources/A.swift"), artifact("Sources/B.swift")]
        static let shop = subject(sources + [control("long line"), generated()])

        static func subject(
            _ artifacts: [Lint.Check.Artifact],
            identity: Swift.String = "shop",
            root: Swift.String = "/shop"
        ) -> Lint.Check.Subject {
            .init(identity: identity, root: root, artifacts: artifacts)
        }

        static func proof(
            _ identity: Swift.String,
            _ rule: Lint.Check.Rule.ID,
            _ expectation: Lint.Rule.Control.Expectation,
            actual: Swift.Int,
            _ verdict: Lint.Check.Artifact.Verdict = .clean
        ) -> Lint.Check.Rule.Control.Evidence {
            .init(identity: identity, rule: rule, expectation: expectation, actualFindings: actual, verdict: verdict)
        }

        static let controls = [
            proof("long line", length, .findings(2), actual: 2),
            proof("short line", length, .clean, actual: 0),
            proof("unordered", order, .findings(1), actual: 1),
        ]

        static func observation(
            _ file: Swift.String,
            _ rule: Lint.Check.Rule.ID,
            applicable: Swift.Bool = true,
            coverage: Lint.Check.Rule.Coverage = .measured
        ) -> Lint.Check.Rule.Observation {
            .init(file: file, rule: rule, applicable: applicable, coverage: coverage)
        }

        static let observations = [
            observation(a, length), observation(a, order), observation(b, length), observation(b, order, applicable: false),
        ]

        static func finding(
            _ file: Swift.String? = Self.a,
            _ rule: Lint.Check.Rule.ID = Self.length,
            line: Swift.UInt = 3,
            message: Swift.String = "too long",
            isWarning: Swift.Bool = false
        ) -> Lint.Check.Finding {
            .init(
                rule: rule,
                diagnostic: .init(
                    location: .init(fileID: file ?? "nowhere", filePath: file.map { "\($0)" }, line: .init(line), column: 1),
                    severity: isWarning ? .warning : .error,
                    identifier: rule.token,
                    message: message
                ),
                repair: .automatic
            )
        }

        static func repair(
            _ file: Swift.String = Self.a,
            _ rule: Lint.Check.Rule.ID = Self.length
        ) -> Lint.Check.Repair.Evidence {
            .init(file: file, rule: rule, disposition: .refused(reason))
        }

        static func evidence(
            _ verdict: Lint.Check.Artifact.Verdict,
            actual: Swift.String = "22",
            artifact: Lint.Check.Artifact = Self.generated(),
            predicate: Lint.Check.Rule.ID = Self.settings,
            subject: Swift.String = "shop"
        ) -> Lint.Check.Artifact.Evidence {
            .init(
                subject: subject,
                artifact: artifact,
                predicate: predicate,
                actual: .init(digest: .init(actual), schema: .init("s")),
                expected: .init(digest: .init("22"), schema: .init("s")),
                verdict: verdict
            )
        }

        static func measurement(
            engine: Lint.Check.Engine.ID = Self.lint,
            subject: Lint.Check.Subject = Self.shop,
            active: [Lint.Check.Rule.ID] = [Self.length, Self.order],
            applicable: [Lint.Check.Rule.ID] = [Self.length, Self.order],
            files: [Swift.String] = [Self.a, Self.b],
            observations: [Lint.Check.Rule.Observation] = Self.observations,
            suppressions: [Lint.Check.Finding] = [],
            repairs: [Lint.Check.Repair.Evidence] = [],
            controls: [Lint.Check.Rule.Control.Evidence] = Self.controls,
            verdict: Lint.Check.Measurement.Verdict = .clean
        ) -> Lint.Check.Measurement {
            .init(
                engine: engine,
                subject: subject,
                rules: .init(active: active, applicable: applicable),
                files: files,
                observations: observations,
                suppressions: suppressions,
                repairs: repairs,
                controls: controls,
                verdict: verdict
            )
        }

        var commitment: Lint.Check.Report.Commitment {
            .init(
                subjects: subjects,
                engines: engines,
                rules: rules,
                requirements: requirements,
                predicates: predicates,
                predicateRequirements: predicateRequirements
            )
        }

        var report: Lint.Check.Report {
            .init(
                scope: scope,
                profile: .init("33"),
                commitment: commitment,
                subjects: reported ?? subjects,
                references: references,
                measurements: measurements,
                artifacts: artifacts,
                controls: controls
            )
        }

        var fault: Lint.Check.Report.Complete.Error? {
            do throws(Lint.Check.Report.Complete.Error) {
                _ = try Lint.Check.Report.Complete(report, expected: expected ?? commitment)
                return nil
            } catch {
                return error
            }
        }
    }
#endif
