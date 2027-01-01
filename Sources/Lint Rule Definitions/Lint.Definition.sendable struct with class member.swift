public import Lint_Place

extension Lint.Definition {
    public static var `sendable struct with class member`: Self {
        Lint.Definition(
            Rule::Rule(
                "sendable struct with class member",
                statement: "`struct: @unchecked Sendable` wrapping a class-typed stored property asserts a safety property the compiler "
                    + "cannot check.",
                reason: "If the wrapped class is itself `Sendable`, the `@unchecked` is redundant — drop it and conform to plain "
                    + "`Sendable`. If it is not, the assertion is unsound: replace the class storage with a value type, or move the "
                    + "mutable state behind an actor or a `Mutex`.",
                basis: .judgement("IMPL-076"),
                fix: nil,
                check: .detector(
                    sees: "a stored property of an `@unchecked Sendable` struct whose written type is a class declared in the file or a "
                        + "known Foundation class; computed and unannotated properties are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "unchecked",
                    at: "Sources/Memory Core/UncheckedClassStorage.swift",
                    "final class Storage {}\nstruct Box: @unchecked Sendable { var storage: Storage }"
                ),
                .passes(
                    "plain",
                    at: "Sources/Memory Core/PlainSendableClassStorage.swift",
                    "final class Storage {}\nstruct Box: Sendable { var storage: Storage }"
                ),
                .passes(
                    "value",
                    at: "Sources/Memory Core/UncheckedValueStorage.swift",
                    "struct Box: @unchecked Sendable { var count: Int }"
                ),
            ]
        )
    }
}
