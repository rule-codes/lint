import Lint_Place
import Testing

@Suite
struct `Guidance.Condition Tests` {
    @Test
    func `a path condition holds where the path has the word`() {
        let condition = Guidance.Condition<Lint.Place>.path(containing: "Macro")
        #expect(condition(Lint.Place("Sources/A Macros/A.swift")))
        #expect(!condition(Lint.Place("Sources/A/A.swift")))
    }
}
