public import Lint_Place

extension Guidance.Rule<Lint.Place> {
    public static var `typed throws cannot use self error`: Self {
        Self(
            "typed throws cannot use self error",
            statement: "`throws(Self.Error)` inside a protocol only resolves when the protocol declares `associatedtype Error`.",
            reason: "Add `associatedtype Error: Swift.Error` to this protocol, or reference a concrete nested error type instead of "
                + "`Self.Error`.",
            basis: .judgement("API-ERR-002"),
            fix: nil,
            applies: .always,
            check: .detector(
                sees: "a `throws(Self.Error)` inside a protocol that declares no `associatedtype Error`; concrete types and "
                    + "extensions are passed over",
                repair: .cheap
            ),
            examples: [
                .breach(
                    "unresolved protocol",
                    at: "Sources/Throws Consumer/UnresolvedSelfError.swift",
                    "protocol Reader { func read() throws(Self.Error) }"
                ),
                .passes(
                    "associated type",
                    at: "Sources/Throws Consumer/AssociatedSelfError.swift",
                    "protocol Reader { associatedtype Error: Swift.Error; func read() throws(Self.Error) }"
                ),
                .passes(
                    "concrete type",
                    at: "Sources/Throws Consumer/ConcreteSelfError.swift",
                    "struct Reader { enum Error: Swift.Error { case invalid }; func read() throws(Self.Error) {} }"
                ),
            ]
        )
    }
}
