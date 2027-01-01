public import Guidance
public import Rule

extension Lint {
    public struct Definition: Sendable {
        public let rule: Rule::Rule
        public let examples: [Lint.Definition.Example]
        private let condition: @Sendable () -> Guidance.Condition<Lint.Place>

        public init(
            _ rule: Rule::Rule,
            applies: @autoclosure @escaping @Sendable () -> Guidance.Condition<Lint.Place>,
            examples: [Lint.Definition.Example]
        ) {
            self.rule = rule
            self.condition = applies
            self.examples = examples
        }
    }
}

extension Lint.Definition {
    public var applies: Guidance.Condition<Lint.Place> { condition() }
}
