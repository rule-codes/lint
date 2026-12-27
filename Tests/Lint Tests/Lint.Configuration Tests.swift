import Lint
import Lint_Place
import Testing

enum `Lint.Configuration Tests` {}

extension `Lint.Configuration Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Configuration Tests`.Test.Unit {
    @Test
    func `Empty configuration has no rules and no excluded paths`() {
        let config = Lint.Configuration.empty
        #expect(config.rules.entries.isEmpty)
        #expect(config.excluded.isEmpty)
        #expect(config.parent == nil)
    }

    @Test
    func `Configuration captures rules from result-builder block`() {
        let config = Lint.Configuration {

        }
        #expect(config.rules.entries.isEmpty)
    }

    @Test
    func `Configuration captures excluded paths`() {
        let config = Lint.Configuration(
            excluded: ["Tests/Fixtures", ".build"]
        ) { [] }
        #expect(config.excluded == ["Tests/Fixtures", ".build"])
    }

    @Test
    func `Configuration captures parent inheritance`() {
        let parent = Lint.Configuration { [] }
        let child = Lint.Configuration(inheriting: parent) { [] }
        #expect(child.parent != nil)
    }

    @Test
    func `rules effective entries empty for empty configuration`() {
        let config = Lint.Configuration.empty
        #expect(config.rules.effective.entries.isEmpty)
    }
}

enum `Lint.Filter Tests` {}

extension `Lint.Filter Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Filter Tests`.Test.Unit {
    @Test
    func `all filter has no constraints`() {
        let filter = Lint.Filter.all
        #expect(filter.included.isEmpty)
        #expect(filter.excluded.isEmpty)
    }

    @Test
    func `including factory captures included prefixes`() {
        let filter = Lint.Filter.including(["Sources"])
        #expect(filter.included == ["Sources"])
        #expect(filter.excluded.isEmpty)
    }

    @Test
    func `excluding factory captures excluded prefixes`() {
        let filter = Lint.Filter.excluding(["Tests/Fixtures"])
        #expect(filter.included.isEmpty)
        #expect(filter.excluded == ["Tests/Fixtures"])
    }
}

extension `Lint.Filter Tests`.Test.`Edge Case` {
    @Test
    func `a prefix matches whole path components only`() {
        let filter = Lint.Filter.including(["Sources/A"])
        #expect(filter.matches(sourcePath: "Sources/A/x.swift"))
        #expect(filter.matches(sourcePath: "Sources/A"))
        #expect(!filter.matches(sourcePath: "Sources/AB/x.swift"))
        #expect(!filter.matches(sourcePath: "Sources/A.swift"))
    }

    @Test
    func `an excluded prefix does not exclude a sibling sharing its spelling`() {
        let filter = Lint.Filter.excluding(["Tests/Fixtures"])
        #expect(!filter.matches(sourcePath: "Tests/Fixtures/x.swift"))
        #expect(filter.matches(sourcePath: "Tests/Fixtures Extra/x.swift"))
    }

    @Test
    func `a prefix ending in a separator and the empty prefix match by directory`() {
        #expect(Lint.Filter.including(["Sources/A/"]).matches(sourcePath: "Sources/A/x.swift"))
        #expect(!Lint.Filter.including(["Sources/A/"]).matches(sourcePath: "Sources/AB/x.swift"))
        #expect(Lint.Filter.including([""]).matches(sourcePath: "Sources/A/x.swift"))
    }
}

extension `Lint.Configuration Tests`.Test.`Edge Case` {
    private static func entry(_ id: Lint.Rule.ID, severity: Diagnostic.Severity? = nil) -> Lint.Rule.Configuration {
        .enable(Lint.Rule(id: id, default: .warning, observe: Lint.Rule.measured { _, _ in [] }), severity: severity)
    }

    @Test
    func `a rule the parent disables stays disabled in the child`() {
        let parent = Lint.Configuration(disabled: ["one"]) { [] }
        let child = Lint.Configuration(inheriting: parent, disabled: ["two"]) {
            Self.entry("one")
            Self.entry("two")
            Self.entry("three")
        }
        #expect(child.rules.effective.disabled == ["one", "two"])
        #expect(child.rules.effective.entries.map(\.rule.id) == ["three"])
    }

    @Test
    func `the child's entry replaces the parent's in the parent's place`() {
        let parent = Lint.Configuration {
            Self.entry("one")
            Self.entry("two")
        }
        let child = Lint.Configuration(inheriting: parent) { Self.entry("one", severity: .error) }
        #expect(child.rules.effective.entries.map(\.rule.id) == ["one", "two"])
        #expect(child.rules.effective.entries.map(\.severity) == [.error, nil])
    }
}
