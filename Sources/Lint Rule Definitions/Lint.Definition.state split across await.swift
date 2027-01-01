public import Lint_Place

extension Lint.Definition {
    public static var `state split across await`: Self {
        Self(
            Rule::Rule(
                "state split across await",
                statement: "this acts on actor state read before an `await`; another call may have changed it while this one "
                    + "was suspended.",
                reason: "Do the read, check and write in one synchronous step, or read the state again after the `await`.",
                basis: .judgement(nil),
                fix: nil,
                check: .detector(
                    sees: "a function of an actor, or with an `isolated` parameter, that writes state it last read before an `await`; "
                        + "closures and nested functions are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "stale write",
                    at: "Sources/Concurrency Consumer/Counter.swift",
                    "actor Counter { var count = 0\nfunc step() async { let n = count; await work(); count = n + 1 } }"
                ),
                .passes(
                    "write before",
                    at: "Sources/Concurrency Consumer/Counter.swift",
                    "actor Counter { var count = 0\nfunc step() async { count += 1; await work() } }"
                ),
                .passes(
                    "read after",
                    at: "Sources/Concurrency Consumer/Counter.swift",
                    "actor Counter { var count = 0\nfunc step() async { await work(); let n = count; count = n + 1 } }"
                ),
            ]
        )
    }
}
