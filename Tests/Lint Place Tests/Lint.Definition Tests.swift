import Lint_Place
import Testing

@Suite
struct `Lint.Definition Tests` {
    static let definition = Lint.Definition(
        Rule::Rule(
            "short name",
            statement: "A name is short.",
            reason: nil,
            basis: .unstated,
            fix: nil,
            check: .none(why: "taste")
        ),
        applies: .tests,
        examples: [
            .breach("long", at: "Tests/A Tests/A.swift", "let abcdef = 1"),
            .passes("short", at: "Tests/A Tests/A.swift", "let a = 1"),
            .outside("in a manifest", at: "Package.swift", "let package = 1"),
            .missed("in a comment", at: "Tests/A Tests/A.swift", why: "comments are not read", "// abcdef"),
        ]
    )

    @Test
    func `a definition applies where its condition holds`() {
        #expect(Self.definition.applies("Tests/A Tests/A.swift"))
        #expect(!Self.definition.applies("Sources/A/A.swift"))
    }

    @Test
    func `an example states its outcome`() {
        let outcomes = Self.definition.examples.map(\.outcome)
        #expect(outcomes == [.breach(1), .passes, .outside, .missed(why: "comments are not read")])
        #expect(Self.definition.examples.map(\.isMissed) == [false, false, false, true])
    }

    @Test
    func `an example stands where the definition applies, unless it stands outside`() {
        #expect(Self.definition.examples.allSatisfy { Self.definition.applies($0.place) == ($0.outcome != .outside) })
    }
}
