public import Lint_Place

extension Lint.Definition {
    public static var `malformed suppression directive`: Self {
        Lint.Definition(
            Rule::Rule(
                "malformed suppression directive",
                statement: "this `swift-linter:` suppression directive does not match the engine grammar and is silently ignored — the "
                    + "finding it targets is NOT suppressed.",
                reason: "Use `// swift-linter:disable:next <rule-id>` or `// swift-linter:disable:line <rule-id>` (no block form and no "
                    + "`enable` form exist).",
                basis: .judgement("LINT-SUPPRESS-001"),
                fix: nil,
                check: .detector(
                    sees: "line comments that start with `swift-linter:` and match neither directive with a rule id; doc comments and "
                        + "other prose are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "block form",
                    at: "Controls/MalformedSuppressionDirective.swift",
                    """
                    // swift-linter:disable unchecked call site
                    let value = compute()
                    """
                ),
                .passes(
                    "well formed disable next",
                    at: "Controls/MalformedSuppressionDirective.swift",
                    "// swift-linter:disable:next unchecked call site\nlet value = compute()"
                ),
            ]
        )
    }
}
