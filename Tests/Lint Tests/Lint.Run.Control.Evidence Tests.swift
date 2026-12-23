import Cardinal
import Lint
import Lint_Place
import Testing

@Suite struct `Lint.Run.Control.Evidence Tests` {

    private static func evidence(
        _ identity: Lint.Rule.Control.ID,
        _ expectation: Lint.Rule.Control.Expectation,
        found: Cardinal,
        _ coverage: Lint.Rule.Coverage = .measured
    ) -> Lint.Run.Control.Evidence {
        .init(identity: identity, rule: "rule", expectation: expectation, actualFindings: found, coverage: coverage)
    }

    @Test
    func `a measured control fails when it finds another number than it expects`() {
        let controls = [
            Self.evidence("clean", .clean, found: 0),
            Self.evidence("noisy", .clean, found: 1),
            Self.evidence("held", .findings(2), found: 2),
            Self.evidence("silent", .findings(2), found: 0),
            Self.evidence("unread", .findings(1), found: 0, .unmeasured(.missingSemanticContext)),
        ]
        #expect(controls.failed.map(\.identity) == ["noisy", "silent"])
        #expect(controls.unmeasured.map(\.identity) == ["unread"])
    }
}
