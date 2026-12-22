extension Lint.Rule.Control {
    init(_ example: Guidance.Rule<Lint.Place>.Example, of rule: Swift::String) {
        let expectation: Expectation =
            switch example.outcome {
            case .breach(let count): .findings(count)
            case .passes, .outside, .missed: .clean
            }
        self.init(
            id: ID("\(rule) \(example.name)"),
            source: example.source,
            path: Lint.Source.Path(example.path),
            expectation: expectation,
            applicability: example.outcome == .outside ? .inapplicable : .applicable
        )
    }
}
