import Lint
import Lint_Place
import Testing

@Suite struct `Lint.Source.Name Tests` {

    @Test
    func `a name is its text, written or given`() {
        let name: Lint.Source.Name = "File.swift"
        let text = "File.swift"
        #expect(name == Lint.Source.Name(text))
        #expect("\(name)" == "File.swift")
    }
}
