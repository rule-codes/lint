#if Check
    import Git
    import Path

    extension Lint.Check.Engine.Driver {
        public static func lint(process: Lint.Check.Engine.Process) -> Self {
            let id = Lint.Check.Engine.ID("swiftlint")
            return Self(
                id: id,
                measure: { subject, profile in
                    let files = sourceSwiftLintFiles(subject)
                    let arguments =
                        [
                            "lint",
                            "--reporter", "json",
                            "--quiet",
                            "--no-cache",
                            "--silence-deprecation-warnings",
                            "--config", profile.configuration.path.description,
                        ]
                        + profile.rules.flatMap { ["--only-rule", $0.token] }
                        + files
                    let result = await process.run(
                        profile.executable,
                        arguments,
                        subject.root,
                        profile.environment
                    )
                    return Lint.Check.Measurement.lint(
                        engine: id,
                        subject: subject,
                        rules: profile.rules,
                        status: result.status,
                        output: result.output,
                        diagnostics: result.diagnostics
                    )
                },
                repair: { _, _ in
                    .init(
                        edits: [],
                        refusals: [
                            .init(code: "unsupported", detail: "swiftlint proposal unavailable")
                        ]
                    )
                }
            )
        }
    }

    internal func sourceSwiftLintFiles(_ subject: Lint.Check.Subject) -> [Swift.String] {
        subject.paths(of: .swift).map { file in
            if subject.root.hasSuffix("/") { return subject.root + file.description }
            return subject.root + "/" + file.description
        }.sorted()
    }
#endif
