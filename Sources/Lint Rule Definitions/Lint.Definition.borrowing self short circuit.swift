public import Lint_Place

extension Lint.Definition {
    public static var `borrowing self short circuit`: Self {
        Lint.Definition(
            Rule::Rule(
                "borrowing self short circuit",
                statement: "operator overload with `borrowing Self` parameters uses `&&` / `||` in its body — Swift 6.3 rejects chained "
                    + "property access across the short-circuit boundary as `borrowed value escapes its borrow scope`.",
                reason: "Use tuple comparison `(lhs.a, lhs.b) < (rhs.a, rhs.b)` or local `let` bindings materialising the values before "
                    + "the short-circuit.",
                basis: .judgement("IMPL-094"),
                fix: nil,
                check: .detector(
                    sees: "operator functions with a `borrowing Self` parameter whose body uses `&&` or `||` on those parameters; other "
                        + "functions are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "disjunction",
                    at: "Sources/Memory Core/BorrowingSelfDisjunction.swift",
                    "public static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool { lhs.priority < rhs.priority || "
                        + "lhs.sequence < rhs.sequence }"
                ),
                .passes(
                    "tuple comparison",
                    at: "Sources/Memory Core/BorrowingSelfTuple.swift",
                    "public static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool { (lhs.priority, lhs.sequence) < "
                        + "(rhs.priority, rhs.sequence) }"
                ),
                .passes(
                    "nonborrowing parameters",
                    at: "Sources/Memory Core/NonborrowingDisjunction.swift",
                    "public static func < (lhs: Self, rhs: Self) -> Bool { lhs.priority < rhs.priority || lhs.sequence < rhs.sequence }"
                ),
            ]
        )
    }
}
