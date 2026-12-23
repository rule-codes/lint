import File_System
import Lint
import Lint_Place
import Path
import Testing

@Suite struct `Lint.Configuration.lift Tests` {

    private static func rule(_ id: Lint.Rule.ID) -> Lint.Rule {
        Lint.Rule(id: id, default: .warning, observe: Lint.Rule.measured { _, _ in [] })
    }

    @Test
    func `a manifest enables the rules the registry knows, less what it disables`() {
        let parent = Lint.Configuration { Lint.Rule.Configuration.enable(Self.rule("inherited")) }
        let configuration = Lint.Configuration.lift(
            manifest: Lint.Manifest(enabled: ["known", "unknown"], disabled: ["inherited"], excluded: ["Generated"]),
            registry: ["known": Self.rule("known")],
            inheriting: parent
        )
        #expect(configuration.rules.effective.entries.map(\.rule.id) == ["known"])
        #expect(configuration.excluded == ["Generated"])
        #expect(configuration.parent?.rules.entries.map(\.rule.id) == ["inherited"])
    }

    @Test
    func `a bundle leaves out the excluded rules, and a disabled entry takes its rule out`() {
        let bundle = ["one", "two"].map { Lint.Rule.Configuration.enable(Self.rule($0)) }
        #expect(bundle.excluding(rules: ["one"]).map(\.rule.id) == ["two"])
        let configuration = Lint.Configuration {
            bundle
            Lint.Rule.Configuration.disable(Self.rule("two"))
        }
        #expect(configuration.rules.effective.entries.map(\.rule.id) == ["one"])
    }
}
