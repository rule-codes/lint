#if Check
    import Lint_Check
    import Lint_Check_SwiftLint
    import Testing

    @Suite struct `Lint.Check.Engine.Driver Tests` {
        typealias Shared = `Lint.Check.Measurement Tests`

        static let profile = Lint.Check.Profile.Engine(
            id: Shared.engine,
            executable: "/bin/swiftlint",
            tool: .init("00"),
            environment: ["LANG": "C"],
            artifactKinds: [.swift],
            rules: Shared.rules,
            configuration: .init(digest: .init("00"), path: "/etc/lint.yml")
        )

        @Test(arguments: ["/repo", "/repo/"])
        func `the driver runs swiftlint on the files of the subject with the rules of the profile, and reads its answer`(_ root: Swift.String) async {
            let driver = Lint.Check.Engine.Driver.lint(
                process: .init { executable, arguments, directory, environment in
                    #expect(executable == "/bin/swiftlint")
                    #expect(directory == root)
                    #expect(environment == ["LANG": "C"])
                    #expect(
                        arguments == [
                            "lint", "--reporter", "json", "--quiet", "--no-cache", "--silence-deprecation-warnings", "--config", "/etc/lint.yml", "--only-rule",
                            "colon", "--only-rule", "line_length", "/repo/A.swift", "/repo/B.swift",
                        ]
                    )
                    return .init(status: 2, output: "[" + Shared.record(severity: #""Error""#) + "]", diagnostics: "")
                }
            )
            let measurement = await driver.measure(Shared.subject(root: root), Self.profile)
            #expect(driver.id == Shared.engine)
            guard case .findings(let findings) = measurement.verdict else {
                Issue.record("expected findings, got \(measurement.verdict)")
                return
            }
            #expect(findings.map(\.rule) == [Shared.rule("colon")])
        }

        @Test func `the driver offers no repair, and says so`() async {
            let driver = Lint.Check.Engine.Driver.lint(process: .init { _, _, _, _ in .init(status: 0, output: "[]", diagnostics: "") })
            let proposal = await driver.repair(Shared.subject(), Self.profile)
            #expect(proposal.edits.isEmpty)
            #expect(proposal.refusals == [.init(code: "unsupported", detail: "swiftlint proposal unavailable")])
        }
    }
#endif
