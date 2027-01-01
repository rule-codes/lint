public import Lint_Place

extension Lint.Definition {
    public static var `redundant refinement`: Self {
        Lint.Definition(
            Rule::Rule(
                "redundant refinement",
                statement: "A composition names no protocol that another of its members already refines in the standard library.",
                reason: "The compiler enforces the refined protocol through the one that refines it.",
                basis: .judgement("API-IMPL-024"),
                fix: nil,
                cases: [
                    .init(
                        "redundant member",
                        "`‹refining› & ‹refined›` — `‹refining›` already refines `‹refined›` in the standard library. The `& ‹refined›` "
                            + "half is redundant; the compiler enforces `‹refined›` through `‹refining›`. Drop the redundant member."
                    )
                ],
                check: .detector(
                    sees: "protocol compositions that name a standard library protocol beside one that refines it",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach("error sendable", at: "Controls/RedundantRefinement.swift", "func f<E: Error & Sendable>(_ error: E) {}"),
                .passes("unrelated composition", at: "Controls/RedundantRefinement.swift", "func f<T: Error & Hashable>(_ t: T) {}"),
            ]
        )
    }
}
