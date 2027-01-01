public import Lint_Place

extension Lint.Definition {
    public static var `mock factory zero collision`: Self {
        Lint.Definition(
            Rule::Rule(
                "mock factory zero collision",
                statement: "`unsafeBitCast(tag, to: T.self)` for pointer-wrapping `BitwiseCopyable` `T` collides with `Optional<T>.none` "
                    + "when `tag == 0`.",
                reason: "Offset: `unsafeBitCast(tag &+ 1, to: T.self)`.",
                basis: .judgement("TEST-028"),
                fix: nil,
                check: .detector(
                    sees: "an `unsafeBitCast` of a bare value in a file under `Tests`; offset values, members, `self`, casts and integer "
                        + "targets are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "bare tag",
                    at: "/Controls/Tests/MockFactoryZeroCollision.swift",
                    "let value = unsafeBitCast(tag, to: UnownedJob.self)"
                ),
                .passes(
                    "offset tag",
                    at: "/Controls/Tests/MockFactoryZeroCollision.swift",
                    "let value = unsafeBitCast(tag &+ 1, to: UnownedJob.self)"
                ),
                .passes(
                    "decoder to integer",
                    at: "/Controls/Tests/MockFactoryZeroCollision.swift",
                    "extension UnownedJob { var tag: Int { unsafe unsafeBitCast(self, to: Int.self) &- 1 } }"
                ),
                .passes(
                    "bare tag to integer",
                    at: "/Controls/Tests/MockFactoryZeroCollision.swift",
                    "let value = unsafeBitCast(tag, to: UInt.self)"
                ),
                .passes(
                    "coerced function pointer",
                    at: "/Controls/Tests/MockFactoryZeroCollision.swift",
                    "action.handler = unsafeBitCast(handler as @convention(c) (Int32) -> Void, to: type(of: action.handler))"
                ),
                .passes(
                    "outside tests",
                    at: "/Controls/Sources/MockFactoryZeroCollision.swift",
                    "let value = unsafeBitCast(tag, to: UnownedJob.self)"
                ),
            ]
        )
    }
}
