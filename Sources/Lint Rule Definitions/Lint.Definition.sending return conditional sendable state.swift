public import Lint_Place

extension Lint.Definition {
    public static var `sending return conditional sendable state`: Self {
        Lint.Definition(
            Rule::Rule(
                "sending return conditional sendable state",
                statement: "this type's `@unchecked Sendable` conformance is conditional on a generic parameter that this return type "
                    + "mentions under a `sending` specifier.",
                reason: "Region isolation re-merges a plain return with `self`'s region at the call site; a `sending`-typed return "
                    + "instead hands out a value disconnected from `self` while this type stays reachable from the original region — "
                    + "the exact race the conditional-Sendable gate exists to prevent. Adding `sending` here is source-compatible with "
                    + "every existing caller, so no test observes the regression; keep the return type plain (per swift-property#7).",
                basis: .judgement(nil),
                fix: nil,
                check: .detector(
                    sees: "a `sending` return of a public or package function or subscript that names a generic parameter on which the "
                        + "same file makes the type `@unchecked Sendable`",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "disconnected",
                    at: "Sources/Memory Core/SendingConditionalState.swift",
                    "public final class State<Base> { public func borrow() -> sending Base? { fatalError() } }\nextension State: "
                        + "@unchecked Sendable where Base: Sendable {}"
                ),
                .passes(
                    "plain",
                    at: "Sources/Memory Core/PlainConditionalState.swift",
                    "public final class State<Base> { public func borrow() -> Base? { fatalError() } }\nextension State: @unchecked "
                        + "Sendable where Base: Sendable {}"
                ),
                .passes(
                    "ungated",
                    at: "Sources/Memory Core/UngatedSendingState.swift",
                    "public final class State<Base> { public func borrow() -> sending Base? { fatalError() } }"
                ),
            ]
        )
    }
}
