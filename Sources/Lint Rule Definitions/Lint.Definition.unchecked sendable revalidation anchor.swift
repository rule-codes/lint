public import Lint_Place

extension Lint.Definition {
    public static var `unchecked sendable revalidation anchor`: Self {
        Self(
            Rule::Rule(
                "unchecked sendable revalidation anchor",
                statement: "`@unchecked Sendable` whose justification cites a compiler limitation MUST carry a revalidation "
                    + "anchor in the declaration's leading trivia.",
                reason: "Required markers: `WHY:` (the limitation), `WHEN TO REMOVE:` (the toolchain / compiler-fix "
                    + "trigger), `TRACKING:` (the experiment path or issue link). Without these, the justification ages "
                    + "into folklore as compilers fix the underlying limitation. If the conformance is NOT "
                    + "compiler-limitation-justified, drop the limitation-citing language from the comment block — this "
                    + "rule fires only when limitation indicators (`compiler`, `until Swift`, `Sendable workaround`, "
                    + "`Category D`, `@_rawLayout`, `WORKAROUND`) are present in the declaration's full leading trivia "
                    + "(not just the line immediately above it).",
                basis: .judgement("MEM-SEND-006"),
                fix: nil,
                check: .detector(
                    sees: "an `@unchecked Sendable` whose leading comments name a compiler limitation and lack `WHY:`, `WHEN TO "
                        + "REMOVE:` or `TRACKING:`",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "incomplete",
                    at: "Sources/Memory Core/IncompleteRevalidationAnchor.swift",
                    "// WHY: Category D — compiler workaround.\nextension Container: @unchecked Sendable {}"
                ),
                .passes(
                    "complete",
                    at: "Sources/Memory Core/CompleteRevalidationAnchor.swift",
                    "// WHY: Category D — compiler workaround.\n// WHEN TO REMOVE: When structural inference lands.\n// TRACKING: issue-1.\nextension Container: @unchecked Sendable {}"
                ),
                .passes(
                    "semantic",
                    at: "Sources/Memory Core/SemanticSendable.swift",
                    "// Callers externally synchronize access.\nextension Container: @unchecked Sendable {}"
                ),
            ]
        )
    }
}
