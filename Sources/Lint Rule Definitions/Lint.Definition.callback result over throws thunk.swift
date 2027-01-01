public import Lint_Place

extension Lint.Definition {
    public static var `callback result over throws thunk`: Self {
        Self(
            Rule::Rule(
                "callback result over throws thunk",
                statement: "callback closure parameters MUST deliver outcomes via a `() throws(E) -> T` thunk, not a `Result<T, "
                    + "E>` value.",
                reason: nil,
                basis: .judgement("IMPL-092"),
                fix: nil,
                check: .detector(
                    sees: "a `Result` with two type arguments among the parameters of a function type, also inside an optional, "
                        + "array, tuple or dictionary value; a returned `Result` is passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "result callback",
                    at: "Sources/Throws Consumer/ResultCallback.swift",
                    "func register(_ callback: (Result<Int, Read.Error>) -> Void) {}"
                ),
                .passes(
                    "typed thunk",
                    at: "Sources/Throws Consumer/TypedThunkCallback.swift",
                    "func register(_ callback: (() throws(Read.Error) -> Int) -> Void) {}"
                ),
                .passes(
                    "return value",
                    at: "Sources/Throws Consumer/ResultReturn.swift",
                    "func read() -> Result<Int, Read.Error> { fatalError() }"
                ),
            ]
        )
    }
}
