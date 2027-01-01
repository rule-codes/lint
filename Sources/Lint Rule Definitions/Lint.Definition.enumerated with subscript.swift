public import Lint_Place

extension Lint.Definition {
    public static var `enumerated with subscript`: Self {
        Lint.Definition(
            Rule::Rule(
                "enumerated with subscript",
                statement: "`for (i, _) in <seq>.enumerated() { ... <seq>[i] }` works on Array but silently breaks on custom Collections "
                    + "whose `Index` is not a 0-based offset (byte position, token offset).",
                reason: "Prefer iterator-based comparison or `zip(a, b)`. Suppress with a `// swift-linter:disable:next enumerated with "
                    + "subscript` and `// REASON:` continuation for confirmed Array call sites.",
                basis: .judgement("PATTERN-058"),
                fix: nil,
                check: .detector(
                    sees: "a `for` over `enumerated()` whose body subscripts the same receiver with the index; other receivers are "
                        + "passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "same receiver",
                    at: "Sources/Idiom Core/EnumeratedSubscript.swift",
                    "func scan(items: [Int]) { for (index, _) in items.enumerated() { use(items[index]) } }"
                ),
                .passes(
                    "element",
                    at: "Sources/Idiom Core/EnumeratedElement.swift",
                    "func scan(items: [Int]) { for (_, element) in items.enumerated() { use(element) } }"
                ),
                .passes(
                    "other receiver",
                    at: "Sources/Idiom Core/EnumeratedOther.swift",
                    "func scan(items: [Int], other: [Int]) { for (index, _) in items.enumerated() { use(other[index]) } }"
                ),
            ]
        )
    }
}
