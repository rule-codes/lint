public import Lint_Place

extension Lint.Definition {
    public static var `statement where expression fits`: Self {
        Self(
            Rule::Rule(
                "statement where expression fits",
                statement: "every branch of this `if` returns or assigns one value; write it as an `if` or `switch` expression "
                    + "(`return if ...`, `let x = if ...`) or a ternary.",
                reason: nil,
                basis: .judgement("SOURCE-EXPRESSION-OVER-STATEMENT"),
                fix: nil,
                check: .detector(
                    sees: "an `if` statement with an `else` whose every branch is one returned value, or one assignment to the same "
                        + "name; other branches are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "returns",
                    at: "Sources/Idiom Consumer/Choice.swift",
                    "func f(_ flag: Bool) -> Int { if flag { return 1 } else { return 2 } }"
                ),
                .breach(
                    "assignments",
                    at: "Sources/Idiom Consumer/Choice.swift",
                    "func f(_ flag: Bool) { var value = 0; if flag { value = 1 } else { value = 2 }; use(value) }"
                ),
                .passes(
                    "expression",
                    at: "Sources/Idiom Consumer/Choice.swift",
                    "func f(_ flag: Bool) -> Int { if flag { 1 } else { 2 } }"
                ),
                .passes(
                    "no else",
                    at: "Sources/Idiom Consumer/Choice.swift",
                    "func f(_ flag: Bool) -> Int { if flag { return 1 }; return 2 }"
                ),
                .passes(
                    "mixed",
                    at: "Sources/Idiom Consumer/Choice.swift",
                    "func f(_ flag: Bool) -> Int { if flag { return 1 } else { log(); return 2 } }"
                ),
            ]
        )
    }
}
