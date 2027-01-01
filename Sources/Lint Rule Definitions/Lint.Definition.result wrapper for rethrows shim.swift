public import Lint_Place

extension Lint.Definition {
    public static var `result wrapper for rethrows shim`: Self {
        Self(
            Rule::Rule(
                "result wrapper for rethrows shim",
                statement: "stdlib `rethrows` higher-order methods erase typed-throws to `any Error`.",
                reason: "Materialise `Result<T, E>` inside the closure, return it, and `try result.get()` outside.",
                basis: .judgement("IMPL-109"),
                fix: nil,
                check: .detector(
                    sees: "an unmarked `try` in a closure given to `map`, `filter`, `reduce` and the like inside a typed-throws "
                        + "declaration; typed closures and a `do` that catches everything are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "map try",
                    at: "Sources/Throws Consumer/RethrowsMap.swift",
                    "func f() throws(Read.Error) { let output = values.map { try transform($0) } }"
                ),
                .passes(
                    "map nonthrowing",
                    at: "Sources/Throws Consumer/NonthrowingMap.swift",
                    "let output = values.map { transform($0) }"
                ),
                .passes(
                    "typed map boundary",
                    at: "Sources/Throws Consumer/TypedThrowsMap.swift",
                    "let output = try values.map { value throws(Read.Error) in "
                        + "try transform(value) }"
                ),
                .passes(
                    "untyped context",
                    at: "Sources/Throws Consumer/UntypedContext.swift",
                    "func f() throws { let output = try values.map { try transform($0) } }"
                ),
            ]
        )
    }
}
