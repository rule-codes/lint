public import Guidance
internal import Rule

extension Lint.Definition {
    @available(*, deprecated, renamed: "Lint.Definition.init(_:applies:examples:)")
    public init(_ rule: Guidance.Rule<Lint.Place>) {
        self.init(
            Rule::Rule(
                rule.id,
                statement: rule.statement,
                reason: rule.reason,
                basis: Rule::Rule.Basis(rule.basis),
                fix: rule.fix,
                cases: rule.cases.map { Rule::Rule.Case($0.name, citing: $0.citations, $0.text) },
                check: Rule::Rule.Check(rule.check)
            ),
            applies: rule.applies,
            examples: rule.examples.map { example in
                let outcome: Lint.Definition.Example.Outcome =
                    switch example.outcome {
                    case .breach(let count): .breach(count)
                    case .passes: .passes
                    case .outside: .outside
                    case .missed(let why): .missed(why: why)
                    }
                return Lint.Definition.Example(name: example.name, place: example.place, source: example.source, outcome: outcome)
            }
        )
    }
}
