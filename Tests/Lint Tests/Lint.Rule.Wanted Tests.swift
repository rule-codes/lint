import File_System
import Lint_Place
import Testing

@testable import Lint

@Suite
struct `Lint.Rule.Wanted Tests` {
    static let definition = Lint.Definition(
        Rule::Rule(
            "wanted fixture",
            statement: "A file is empty.",
            reason: nil,
            basis: .unstated,
            fix: nil,
            check: .wanted(issue: "rule-codes/Issues#372")
        ),
        applies: .always,
        examples: [.breach("constant", at: "Sources/A/A.swift", "let a = 1")]
    )

    static let rule = Lint.Rule(definition) { source in [Lint.Rule.Site(source.tree)] }

    static func root(testFile: Swift.String = #filePath) throws -> File.Path {
        var components: [Swift.String] =
            testFile
            .split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" })
            .map(Swift.String.init)
        _ = components.popLast()
        _ = components.popLast()
        components.append("Fixtures")
        components.append("brand-prepass-fixture")
        return try File.Path(components.joined(separator: "/"))
    }

    @Test
    func `a rule whose check is wanted keeps its definition, has no controls and gives no findings`() {
        #expect(Self.rule.definition?.rule.check == .wanted(issue: "rule-codes/Issues#372"))
        #expect(Self.rule.controls.isEmpty)
        let observation = Self.rule.observe(.fixture("let a = 1", path: "Sources/A/A.swift"), .error)
        #expect(observation.findings.isEmpty)
        #expect(observation.coverage == .measured)
        #expect(!observation.applicability.isApplicable)
    }

    @Test
    func `a run accepts a rule whose check is wanted`() throws {
        let configuration = Lint.Configuration {
            .enable(Self.rule)
        }
        let outcome = try Lint.Run.run(paths: [try Self.root()], capturing: .all, configuration: configuration)
        #expect(!outcome.files.isEmpty)
        #expect(outcome.findings.isEmpty)
        #expect(outcome.controls.isEmpty)
        #expect(outcome.applicable.isEmpty)
    }

    @Test
    func `a run accepts a wanted rule that excludes a target`() throws {
        let target = try Lint.Profile.Target("Alpha", sourceRoot: "Sources/Alpha/")
        let applicability = try Lint.Profile.Applicability(rule: "wanted fixture", excludedTargets: [target])
        let configured = applicability.apply(to: .enable(Self.rule))
        #expect(configured.rule.definition?.rule.id == "wanted fixture")
        #expect(configured.rule.controls.isEmpty)
        let configuration = Lint.Configuration {
            configured
        }
        let outcome = try Lint.Run.run(paths: [try Self.root()], capturing: .all, configuration: configuration)
        #expect(outcome.findings.isEmpty)
    }
}
