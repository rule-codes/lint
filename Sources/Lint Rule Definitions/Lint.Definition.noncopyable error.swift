public import Lint_Place

extension Lint.Definition {
    public static var `noncopyable error`: Self {
        Lint.Definition(
            Rule::Rule(
                "noncopyable error",
                statement: "`Error`-conforming types MUST NOT suppress `Copyable`.",
                reason: "`Swift.Error`'s existential boxing requires `Copyable`. A `~Copyable` Error type fails to compile or to "
                    + "interoperate with the throwing protocol surface. Use a non-throwing `Outcome` enum (`.success`/`.failure`) "
                    + "carrying the move-only value, or hold the move-only state in a copyable handle and reference it from the error.",
                basis: .judgement("MEM-COPY-002"),
                fix: nil,
                check: .detector(
                    sees: "a `~Copyable` type that conforms to `Error` in its declaration or an extension in the same file; a "
                        + "conformance conditional on every noncopyable parameter being copyable is passed over, except for a parameter that "
                        + "the type's own `Copyable` extension leaves `~Copyable`",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach("conformance", at: "Sources/Memory Core/NoncopyableError.swift", "struct Failure: Error, ~Copyable {}"),
                .passes("copyable", at: "Sources/Memory Core/CopyableError.swift", "struct Failure: Error {}"),
                .passes(
                    "conditional copyable",
                    at: "Sources/Either/Either.swift",
                    "enum Either<Left: ~Copyable, Right: ~Copyable>: ~Copyable {}\nextension Either: Copyable where Left: Copyable, "
                        + "Right: Copyable {}\nextension Either: Swift.Error where Left: Swift.Error, Right: Swift.Error {}"
                ),
                .breach(
                    "conditional on one parameter",
                    at: "Sources/Either/Either.swift",
                    "enum Either<Left: ~Copyable, Right: ~Copyable>: ~Copyable {}\nextension Either: Error where Left: Error {}"
                ),
                .passes(
                    "conditional pack",
                    at: "Sources/Coproduct/Coproduct.swift",
                    "struct Coproduct<each Element: ~Copyable>: ~Copyable {}\nextension Coproduct: Swift::Error where repeat each "
                        + "Element: Swift::Error {}"
                ),
                .passes(
                    "phantom parameter",
                    at: "Sources/Tagged/Tagged.swift",
                    "struct Tagged<Tag: ~Copyable, Value: ~Copyable>: ~Copyable {}\nextension Tagged: Copyable where Tag: ~Copyable, "
                        + "Value: Copyable {}\nextension Tagged: Error where Tag: ~Copyable, Value: Error {}"
                ),
                .passes("nonerror", at: "Sources/Memory Core/NoncopyableToken.swift", "struct Token: ~Copyable {}"),
            ]
        )
    }
}
