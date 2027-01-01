public import Lint_Place

extension Lint.Definition {
    public static var `comment`: Self {
        Lint.Definition(
            Rule::Rule(
                "comment",
                statement: "Swift carries no comments, `///` and `/* */` included; a name says what, a type or a test whose name states "
                    + "it says why, an issue link in a name records a workaround, and history is dropped.",
                reason: "Admitted: `// swift-linter:` directives and the one `// REASON:` line directly under one.",
                basis: .judgement(nil),
                fix: nil,
                check: .detector(
                    sees: "every comment in the file; `// swift-linter:` directives, the `// REASON:` line under one and the tools "
                        + "version line are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach("line", at: "Sources/Core/Value.swift", "// Implementation note\nstruct Value {}"),
                .breach("documentation", at: "Sources/Core/Value.swift", count: 2, "/// A value.\n/** A block. */\nstruct Value {}"),
                .breach("block and trailing", at: "Sources/Core/Value.swift", count: 2, "/* block */\nlet value = 1 // trailing"),
                .breach(
                    "marker",
                    at: "Sources/Core/Value.swift",
                    count: 2,
                    "// SAFETY: allocated once.\n// TRACKING: rule-codes/Issues#1\nstruct Value {}"
                ),
                .breach("test", at: "Tests/Core Tests/Value Tests.swift", "// Test note\nstruct Value {}"),
                .breach("manifest", at: "Package.swift", "// swift-tools-version: 6.4\n// The package.\nimport PackageDescription"),
                .passes("directive", at: "Sources/Core/Value.swift", "// swift-linter:disable:next comment\nstruct Value {}"),
                .passes(
                    "directive reason",
                    at: "Sources/Core/Value.swift",
                    "func f() {\n    // swift-linter:disable:next do throws for typed catch\n    // REASON: Task.sleep throws "
                        + "untyped\n    try await Task.sleep(for: .seconds(1))\n}"
                ),
                .breach("reason without directive", at: "Sources/Core/Value.swift", "// REASON: no directive above\nstruct Value {}"),
                .breach(
                    "reason after a blank line",
                    at: "Sources/Core/Value.swift",
                    "// swift-linter:disable:next comment\n\n// REASON: detached\nstruct Value {}"
                ),
                .breach(
                    "second reason line",
                    at: "Sources/Core/Value.swift",
                    "// swift-linter:disable:next comment\n// REASON: one\n// and more\nstruct Value {}"
                ),
                .passes("string", at: "Sources/Core/Value.swift", "let text = \"// not a comment\""),
            ]
        )
    }
}
