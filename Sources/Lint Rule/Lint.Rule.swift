#if Rule
    public import Lint_Place
    public import Lint
    internal import SwiftParser

    extension Lint.Rule {

        public func outcomes() -> [Outcome] {
            controls.map { control in
                let tree = Parser.parse(source: control.source)
                let parsed = Lint.Source.parsed(
                    tree,
                    file: Lint.Source.Name(control.path.portable),
                    path: control.path,
                    types: Lint.Brand.types(in: tree),
                    index: control.index(tree: tree) { Parser.parse(source: $0) }
                )
                let observation = observe(parsed, .warning)
                return Outcome(
                    control: control.id.underlying,
                    expected: Outcome.Tally(findings: control.expectation.count, applicability: control.applicability),
                    actual: Outcome.Tally(findings: observation.findings.count, applicability: observation.applicability)
                )
            }
        }
    }
#endif
