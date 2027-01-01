public import Lint_Place

extension Lint.Definition {
    public static var `extension noncopyable constraint`: Self {
        Lint.Definition(
            Rule::Rule(
                "extension noncopyable constraint",
                statement: "extensions on `~Copyable`-aware generic types MUST include explicit `where ... ~Copyable` constraints.",
                reason: "Without it, the extension is implicitly `where Element: Copyable` and the surface silently shrinks. Add `where "
                    + "Element: ~Copyable` (or the matching constraint name for your type's generic parameter).",
                basis: .judgement("MEM-COPY-004"),
                fix: nil,
                check: .detector(
                    sees: "an extension of a generic type that uses ownership of its parameters and whose `where` clause says nothing of "
                        + "`Copyable`; known copyable standard library types and pack expansions are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .passes(
                    "copyable implying where",
                    at: "Sources/X/Container+Numeric.swift",
                    "extension Container where Element: SignedNumeric { consuming func transfer() {} }"
                ),
                .passes(
                    "same type where",
                    at: "Sources/X/Container+UInt.swift",
                    "extension Container where Element == UInt { consuming func transfer() {} }"
                ),
                .breach(
                    "missing",
                    at: "Sources/Memory Core/MissingNoncopyableConstraint.swift",
                    "extension Container<Element> { consuming func transfer() {} }"
                ),
                .passes(
                    "explicit",
                    at: "Sources/Memory Core/ExplicitNoncopyableConstraint.swift",
                    "extension Container where Element: ~Copyable { consuming func transfer() {} }"
                ),
                .passes(
                    "member parameter",
                    at: "Sources/X/Box+Inspect.swift",
                    "extension Box<Element> { func inspect(_ value: borrowing some ~Copyable) {} }"
                ),
                .passes(
                    "no ownership",
                    at: "Sources/Memory Core/NoOwnershipSurface.swift",
                    "extension Container<Element> { func describe() -> String { \"\" } }"
                ),
            ]
        )
    }
}
