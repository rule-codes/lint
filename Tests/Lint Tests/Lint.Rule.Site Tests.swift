import Lint
import Lint_Place
import SwiftSyntax
import Testing

@Suite
struct `Lint.Rule.Site Tests` {
    static let definition = Lint.Definition(
        Rule::Rule(
            "a site",
            statement: "A file has no declaration.",
            reason: nil,
            basis: .unstated,
            fix: nil,
            check: .detector(sees: "a declaration", repair: .cheap)
        ),
        applies: .always,
        examples: []
    )

    @Test
    func `a site named by a case stands where the node stands and keeps its values`() throws {
        let source = Lint.Source.Parsed.fixture("\nlet a = 1")
        let node = try #require(source.tree.statements.first)
        let site = Lint.Rule.Site(node, case: "constant", ["name": "a"], severity: .error)
        #expect(site.position == node.positionAfterSkippingLeadingTrivia)
        #expect(site.named == "constant")
        #expect(site.values == ["name": "a"])
        #expect(site.severity == .error)
    }

    @Test
    func `a rule that states no repair refuses it, also once it is located`() {
        let source = Lint.Source.Parsed.fixture("let a = 1")
        let repository = Lint.Place.Repository("a", kind: "atom")
        let bySites = Lint.Rule(Self.definition) { _ in [] }
        let byObservation = Lint.Rule(Self.definition, observe: { _, _ in .init(findings: [], coverage: .measured) })
        for rule in [bySites, byObservation, bySites.located(in: repository)] {
            guard case .refused(.repairUnavailable) = rule.repair(source) else {
                Issue.record("\(rule.id) offered a repair")
                continue
            }
        }
    }
}
