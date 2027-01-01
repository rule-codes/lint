#if Check
    import Git
    import Lint_Check
    import Lint_Check_Report
    import Testing

    extension Lint.Check.Report.Commitment {
        @Suite struct Test {
            typealias Fixture = Lint.Check.Report.Fixture

            @Test func `the order in which a commitment is stated is no part of it`() {
                let bakery = Fixture.subject([], identity: "bakery")
                let engines = [
                    Lint.Check.Report.Commitment.Engine(id: Fixture.lint, artifactKinds: [.swift, .configuration]),
                    .init(id: Fixture.policy, artifactKinds: [.configuration]),
                ]
                let requirements = [
                    Lint.Check.Report.Commitment.Requirement(
                        subject: "bakery",
                        engine: Fixture.lint,
                        artifacts: ["A.swift", "B.swift"],
                        rules: [Fixture.length, Fixture.order]
                    ),
                    .init(subject: "shop", engine: Fixture.lint, artifacts: [], rules: []),
                    .init(subject: "shop", engine: Fixture.policy, artifacts: [], rules: []),
                ]
                let predicates = [
                    Lint.Check.Report.Commitment.Predicate(id: Fixture.length, artifactKinds: [.configuration, .swift]),
                    .init(id: Fixture.order, artifactKinds: []),
                    .init(id: Fixture.settings, artifactKinds: []),
                ]
                let asked = [
                    Lint.Check.Report.Commitment.Predicate.Requirement(
                        subject: "bakery",
                        artifacts: ["A.swift", "B.swift"],
                        predicates: [Fixture.length, Fixture.order, Fixture.settings]
                    ),
                    .init(subject: "shop", artifacts: ["A.swift"], predicates: []),
                    .init(subject: "shop", artifacts: ["B.swift"], predicates: []),
                ]
                let rules = Fixture().rules
                let stated = Lint.Check.Report.Commitment(
                    subjects: [Fixture.shop, bakery],
                    engines: engines.reversed(),
                    rules: rules.reversed().map { .init(id: $0.id, controls: $0.controls.reversed()) },
                    requirements: requirements.reversed().map {
                        .init(subject: $0.subject, engine: $0.engine, artifacts: $0.artifacts.reversed(), rules: $0.rules.reversed())
                    },
                    predicates: predicates.reversed().map { .init(id: $0.id, artifactKinds: $0.artifactKinds.reversed()) },
                    predicateRequirements: asked.reversed().map {
                        .init(subject: $0.subject, artifacts: $0.artifacts.reversed(), predicates: $0.predicates.reversed())
                    }
                )
                #expect(stated.subjects.map(\.identity) == ["bakery", "shop"])
                #expect(stated.engines == engines)
                #expect(stated.engines[0].artifactKinds == [.configuration, .swift])
                #expect(stated.rules == rules)
                #expect(stated.requirements == requirements)
                #expect(stated.predicates == predicates)
                #expect(stated.predicateRequirements == asked)
            }
        }
    }
#endif
