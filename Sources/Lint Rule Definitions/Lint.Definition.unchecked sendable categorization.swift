public import Lint_Place

extension Lint.Definition {
    public static var `unchecked sendable categorization`: Self {
        Lint.Definition(
            Rule::Rule(
                "unchecked sendable categorization",
                statement: "`@unchecked Sendable` MUST NOT be paired with `@unsafe` on the same conformance clause.",
                reason: "Per SE-0458, `@unsafe` is scoped to the four memory-safety dimensions (lifetime/bounds/type/initialization); "
                    + "thread safety is the separate fifth dimension carried by `@unchecked Sendable` alone. Drop the `@unsafe` from "
                    + "the conformance clause. If memory-safety unsafety is fundamental to the type, apply `@unsafe` on the type or "
                    + "extension declaration (a different syntactic position) instead. The Category (A/B/C/D) is documentation "
                    + "discipline carried in a `## Safety Invariant` doc-comment or adjacent `// SAFETY:` / `// WHY:` block, NOT a "
                    + "trigger for `@unsafe`.",
                basis: .judgement("MEM-SAFE-024"),
                fix: nil,
                check: .detector(
                    sees: "an inherited `Sendable` that carries both `@unsafe` and `@unchecked`; `@unsafe` on the declaration is passed "
                        + "over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "unsafe conformance",
                    at: "Controls/UncheckedSendableCategorization.swift",
                    "final class Fixture: @unsafe @unchecked Sendable {}"
                ),
                .passes("unchecked alone", at: "Controls/UncheckedSendableCategorization.swift", "final class Foo: @unchecked Sendable {}"),
            ]
        )
    }
}
