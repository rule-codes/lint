public import Lint_Place

extension Lint.Definition {
    public static var `literal conformance shadows validating init`: Self {
        Lint.Definition(
            Rule::Rule(
                "literal conformance shadows validating init",
                statement: "a type conforming to `ExpressibleByStringLiteral` also declares a throwing `init(_: some StringProtocol)`, "
                    + "so string-literal construction bypasses that validating initializer.",
                reason: "Remove the literal conformance.",
                basis: .judgement(nil),
                fix: nil,
                check: .detector(
                    sees: "a string literal conformance and a throwing `init(_: some StringProtocol)` of the same type in one file",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "violation",
                    at: "Sources/Idiom Core/Value.swift",
                    "struct Value: ExpressibleByStringLiteral { init(_ value: some StringProtocol) throws {} }"
                ),
                .passes("lawful", at: "Sources/Idiom Core/Value.swift", "struct Value { init(_ value: some StringProtocol) throws {} }"),
                .breach(
                    "near miss",
                    at: "Sources/Idiom Core/Value.swift",
                    "struct Value {}\nextension Value: Swift.ExpressibleByStringLiteral {}\nextension Value { init(_ value: some "
                        + "Swift.StringProtocol) throws(Value.Error) {} }"
                ),
            ]
        )
    }
}
