#if Rule
    internal import Cardinal
    public import Lint
    internal import SwiftParser

    extension Lint.Rule {

        public func outcomes() -> [Outcome] {
            controls.map { control in
                let parsed = Lint.Source.parsed(
                    from: control.source,
                    file: Lint.Source.Name(control.path.underlying),
                    path: control.path,
                    index: control.index(tree: Parser.parse(source: control.source)) { Parser.parse(source: $0) }
                )
                let observation = observe(parsed, .warning)
                return Outcome(
                    control: control.id.underlying,
                    expected: Outcome.Tally(count: Cardinal(UInt(control.expectation.count)), applicability: control.applicability),
                    actual: Outcome.Tally(count: Cardinal(UInt(observation.findings.count)), applicability: observation.applicability)
                )
            }
        }
    }
#endif
