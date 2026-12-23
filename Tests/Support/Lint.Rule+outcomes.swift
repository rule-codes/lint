public import Lint_Place

#if Rule
    internal import Cardinal
    public import Lint_Rule

    extension Lint.Rule {

        public func outcomesOnDisk() throws(Lint.Source.Fixture.Failure) -> [Outcome] {
            var outcomes: [Outcome] = []
            for example in definition?.examples ?? [] where example.place.surroundings.onDisk {
                let path = example.place.path
                let files = example.place.surroundings.files.merging([path: example.source], uniquingKeysWith: { $1 })
                let fixture = try Lint.Source.Fixture(files: files)
                let observation = observe(fixture.parsed(path), .warning)
                let count = if case .breach(let count) = example.outcome { count } else { 0 }
                outcomes.append(
                    Outcome(
                        control: "\(id.underlying) \(example.name)",
                        expected: .init(
                            count: Cardinal(UInt(count)),
                            applicability: example.outcome == .outside ? .inapplicable : .applicable
                        ),
                        actual: .init(count: Cardinal(UInt(observation.findings.count)), applicability: observation.applicability)
                    )
                )
            }
            return outcomes
        }
    }
#endif
