import Lint
import Lint_Place
import Testing

@Suite struct `Lint.Rule.Outcome Tests` {

    @Test
    func `an outcome holds when count and applicability are the expected ones`() {
        let expected = Lint.Rule.Outcome.Tally(count: 1, applicability: .applicable)
        #expect(Lint.Rule.Outcome(control: "control", expected: expected, actual: expected).holds)
        #expect(
            !Lint.Rule.Outcome(control: "control", expected: expected, actual: .init(count: 1, applicability: .inapplicable)).holds
        )
    }

    @Test
    func `an outcome says what was expected and what came`() {
        let outcome = Lint.Rule.Outcome(
            control: "control",
            expected: .init(count: 2, applicability: .applicable),
            actual: .init(count: 0, applicability: .inapplicable)
        )
        #expect(outcome.description == "control: expected 2 (applicable), got 0 (inapplicable)")
        #expect(outcome.actual.description == "0 (inapplicable)")
    }
}
