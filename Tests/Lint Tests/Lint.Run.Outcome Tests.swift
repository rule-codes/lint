import File_System
import Lint
import Lint_Place
import Testing

@Suite struct `Lint.Run.Outcome Tests` {

    @Test
    func `a finding a rule places in another file makes that file applicable and gives it the repair`() throws {
        let rule = Lint.Rule(
            id: "elsewhere fixture",
            default: .warning,
            controls: [
                .init(id: "elsewhere fixture positive", source: "struct Fixture {}", path: "Fixture.swift", expectation: .clean)
            ],
            observe: { source, severity in
                let path = source.file.name.path.portable
                guard path.hasSuffix("/x.swift") else {
                    return Lint.Rule.Observation(findings: [], coverage: .measured, applicability: .inapplicable)
                }
                let other = Swift.String(path.dropLast("A/x.swift".count)) + "B/y.swift"
                return Lint.Rule.Observation(
                    findings: [
                        Diagnostic.Record(
                            location: Source.Location(fileID: other, filePath: "\(other)", line: 1, column: 1),
                            severity: severity,
                            identifier: "elsewhere fixture",
                            message: "fixture finding"
                        )
                    ],
                    coverage: .measured
                )
            }
        )
        let outcome = try Lint.Run.run(
            paths: [try Self.fixtureRoot(named: "path-filter-fixture")],
            capturing: .all,
            configuration: Lint.Configuration { Lint.Rule.Configuration.enable(rule) }
        )
        let applicable = outcome.observations.filter { $0.applicability == .applicable }.map(\.file.portable)
        let repaired = outcome.repairs.map(\.file.portable)
        #expect(outcome.findings.count == 1)
        #expect(applicable.contains { $0.hasSuffix("B/y.swift") })
        #expect(repaired.count == 1)
        #expect(repaired.allSatisfy { $0.hasSuffix("B/y.swift") })

        let both = try Lint.Run.run(
            paths: [try Self.fixtureRoot(named: "path-filter-fixture")],
            capturing: .all,
            configuration: Lint.Configuration {
                Lint.Rule.Configuration.enable(rule)
                Lint.Rule.Configuration.enable(Self.rule(id: "warning fixture", severity: .warning))
            }
        )
        #expect(both.repairs.filter { $0.rule == "elsewhere fixture" }.map(\.file.portable) == repaired)
        #expect(both.repairs.filter { $0.rule == "warning fixture" }.count == both.files.count)
    }

    private static func fixtureRoot(
        named name: Swift.String = "brand-consumer-fixture",
        testFile: Swift.String = #filePath
    ) throws(Path::Path.Error) -> File.Path {
        var components: [Swift.String] =
            testFile
            .split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" })
            .map(Swift.String.init)
        _ = components.popLast()
        _ = components.popLast()
        components.append("Fixtures")
        components.append(name)
        return try File.Path(components.joined(separator: "/"))
    }

    private static func rule(
        id: Swift.String,
        severity: Diagnostic.Severity
    ) -> Lint.Rule {
        Lint.Rule(
            id: Lint.Rule.ID(_unchecked: id),
            default: severity,
            controls: [
                .init(
                    id: .init(_unchecked: id + " positive"),
                    source: "struct Fixture {}",
                    path: "Fixture.swift",
                    expectation: .findings(1)
                )
            ],
            observe: Lint.Rule.measured { source, severity in
                [
                    Diagnostic.Record(
                        location: Source.Location(
                            fileID: source.file.name.id,
                            filePath: source.file.name.path,
                            line: 1,
                            column: 1
                        ),
                        severity: severity,
                        identifier: id,
                        message: "fixture finding"
                    )
                ]
            }
        )
    }

    @Test
    func `errors and warnings are violations, and the summary counts what ran`() throws {
        let configuration = Lint.Configuration {
            Lint.Rule.Configuration.enable(Self.rule(id: "error fixture", severity: .error))
            Lint.Rule.Configuration.enable(Self.rule(id: "warning fixture", severity: .warning))
            Lint.Rule.Configuration.enable(Self.rule(id: "prompt fixture", severity: .note))
            Lint.Rule.Configuration.enable(Self.silent)
        }
        let outcome = try Lint.Run.run(paths: [try Self.fixtureRoot()], capturing: .all, configuration: configuration)

        #expect(outcome.findings.count == 3)
        #expect(outcome.violations.map(\.record.severity) == [.error, .warning])
        #expect(outcome.applicable == ["error fixture", "warning fixture", "prompt fixture"])
        let expected = Lint.Run.Summary(
            files: 1,
            rules: 4,
            applicable: 3,
            observations: 3,
            measured: 3,
            unmeasured: 1,
            findings: 3,
            suppressed: 0,
            repairs: 3
        )
        #expect(outcome.summary == expected)

        #expect(Lint.Run.Policy.strict.fails(for: outcome.findings))
        #expect(!Lint.Run.Policy.strict.fails(for: outcome.findings.filter { $0.record.severity != .error }))
        #expect(!Lint.Run.Policy.advisory.fails(for: outcome.findings))
        #expect(Lint.Run.Policy.allCases.map(\.token) == ["advisory", "strict"])
    }

    @Test
    func `a control is read with its sibling files`() throws {
        let rule = Lint.Rule(
            id: "sibling fixture",
            default: .warning,
            controls: [
                .init(
                    id: "sibling fixture positive",
                    source: "import Alpha",
                    path: "Sources/Example/One.swift",
                    expectation: .clean,
                    files: ["Sources/Example/Two.swift": "import Beta"]
                )
            ],
            observe: { source, _ in
                Lint.Rule.Observation(
                    findings: [],
                    coverage: source.index.imports.count == 2 ? .measured : .unmeasured(.missingSemanticContext)
                )
            }
        )
        let outcome = try Lint.Run.run(
            paths: [],
            capturing: .all,
            configuration: Lint.Configuration { Lint.Rule.Configuration.enable(rule) }
        )
        #expect(outcome.controls.map(\.coverage) == [.measured])
    }

    private static let silent = Lint.Rule(
        id: "silent fixture",
        default: .warning,
        controls: [.init(id: "silent fixture clean", source: "", path: "Fixture.swift", expectation: .clean)],
        observe: { _, _ in
            Lint.Rule.Observation(findings: [], coverage: .unmeasured(.missingSemanticContext), applicability: .inapplicable)
        }
    )
}
