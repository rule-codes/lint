#if Rule
    public import Lint_Place
    public import Lint_Rule

    extension Lint.Rule {

        public func outcomes(in _: Lint.Source.Fixture.Type) throws(Lint.Source.Fixture.Failure) -> [Outcome] {
            var outcomes: [Outcome] = []
            for example in definition?.examples ?? [] where example.place.surroundings.onDisk {
                let path = example.place.path.portable
                var files = Dictionary(uniqueKeysWithValues: example.place.surroundings.files.map { ($0.key.portable, $0.value) })
                files[path] = example.source
                let fixture = try Lint.Source.Fixture(files: files)
                let observation = observe(fixture.parsed(path), .warning)
                let count = if case .breach(let count) = example.outcome { Int(bitPattern: count) } else { 0 }
                outcomes.append(
                    Outcome(
                        control: "\(id.underlying) \(example.name)",
                        expected: .init(findings: count, applicability: example.outcome == .outside ? .inapplicable : .applicable),
                        actual: .init(findings: observation.findings.count, applicability: observation.applicability)
                    )
                )
            }
            return outcomes
        }
    }
#endif
