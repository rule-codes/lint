public import Lint_Place

extension Lint.Definition {
    public static var `parameter position`: Self {
        Self(
            Rule::Rule(
                "parameter position",
                statement: "closure parameters MUST occupy the final positions of the signature.",
                reason: "A non-closure parameter MUST NOT appear after a closure parameter — moves the trailing-closure call "
                    + "site. Reorder non-closure parameters before all closure parameters; typed-throws thunks (`() "
                    + "throws(E) -> T`) count as closures per [IMPL-092].",
                basis: .judgement("API-IMPL-012"),
                fix: nil,
                check: .detector(
                    sees: "a parameter of a function or initializer that is no closure and follows a closure parameter",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "nonclosure after closure",
                    at: "Sources/Closure Core/ClosureThenValue.swift",
                    "func perform(body: () -> Void, count: Int) {}"
                ),
                .passes(
                    "trailing closure",
                    at: "Sources/Closure Core/ValueThenClosure.swift",
                    "func perform(count: Int, body: () -> Void) {}"
                ),
                .passes(
                    "trailing closures",
                    at: "Sources/Closure Core/TrailingClosures.swift",
                    "func perform(count: Int, body: () -> Void, completion: () -> Void) {}"
                ),
            ]
        )
    }
}
