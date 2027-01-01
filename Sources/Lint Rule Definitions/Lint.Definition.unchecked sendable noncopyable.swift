public import Lint_Place

extension Lint.Definition {
    public static var `unchecked sendable noncopyable`: Self {
        Lint.Definition(
            Rule::Rule(
                "unchecked sendable noncopyable",
                statement: "`~Copyable` structs whose stored properties are all `Sendable` MUST use plain `Sendable`.",
                reason: "The compiler synthesises and checks `Sendable` for `~Copyable` structs the same way as for `Copyable` ones — "
                    + "there is no inference gap. `@unchecked Sendable` here is a misleading safety claim. Drop `@unchecked` and let "
                    + "the checker verify. (Structs storing an unsafe pointer, `OpaquePointer`, `Unmanaged`, `AnyObject` or a "
                    + "non-`@Sendable` function are not flagged, nor is a `@_rawLayout` struct, which the compiler gives no checked "
                    + "`Sendable`.)",
                basis: .judgement("MEM-SEND-004"),
                fix: nil,
                check: .detector(
                    sees: "a `~Copyable` struct with `@unchecked Sendable`; structs that store a pointer, `Unmanaged`, `AnyObject` or a "
                        + "non-`@Sendable` function, and `@_rawLayout` structs, are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "unchecked conformance",
                    at: "Controls/UncheckedSendableNoncopyable.swift",
                    "struct Reader: ~Copyable, @unchecked Sendable {}"
                ),
                .passes("plain sendable", at: "Controls/UncheckedSendableNoncopyable.swift", "struct Reader: ~Copyable, Sendable {}"),
                .passes(
                    "raw layout",
                    at: "Controls/UncheckedSendableNoncopyable.swift",
                    "@_rawLayout(likeArrayOf: UInt8, count: 4) struct Storage: ~Copyable, @unchecked Sendable {}"
                ),
            ]
        )
    }
}
