public import Lint_Place

extension Lint.Definition {
    public static var `discarded task`: Self {
        Self(
            Rule::Rule(
                "discarded task",
                statement: "A task is awaited, cancelled or stored by its owner.",
                reason: "A task that nothing awaits, cancels or reports errors from outlives its owner.",
                basis: .judgement(nil),
                fix: nil,
                cases: [
                    .init(
                        "discarded",
                        "nothing awaits, cancels or reports errors from this task, and it outlives its owner. Make the work structured "
                            + "(`async let`, a task group), await it, or store the task so its owner cancels it."
                    ),
                    .init(
                        "wake",
                        "a task started in `onCancel:` or a `deinit` outlives its owner and nothing awaits it. Waking cancelled "
                            + "waiters is synchronous: call the wake-up directly, as pool does. A `deinit` cannot await cleanup that "
                            + "is async, also not on values it took out of its object: give the owner an `async` method that does the "
                            + "cleanup, such as `shutdown()`, and let the `deinit` only release, as pool does."
                    ),
                ],
                check: .detector(
                    sees: "a `Task` or `Task.immediate` written as a statement or assigned to `_`; a task that is stored, awaited or "
                        + "returned, a task whose closure only waits for another one (`_ = await other.result`, "
                        + "`_ = try? await other.value`), an executable target, a test support folder and a file outside `Sources/` "
                        + "are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "statement",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "func f() { Task { await save() } }"
                ),
                .breach(
                    "discard assignment",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "func f() { _ = Task.immediate { await save() } }"
                ),
                .breach(
                    "async cleanup in deinit",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "final class C { var items: [Int] = []\ndeinit { let items = items; Task { for item in items { await close(item) } } } }"
                ),
                .passes(
                    "async cleanup in a method",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "final class C { var items: [Int] = []\nfunc shutdown() async { for item in items { await close(item) } } }"
                ),
                .passes(
                    "stored",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "final class C { var saveTask: Task<Void, Never>?\nfunc f() { saveTask = Task { await save() } } }"
                ),
                .passes(
                    "awaited",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "func f() async { let t = Task { await save() }; await t.value }"
                ),
                .passes(
                    "waits for another task",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "func f(t: Task<Int, Never>) { Task(priority: .high) { _ = await t.result } }"
                ),
                .breach(
                    "waits and does more",
                    at: "Sources/Concurrency Consumer/Save.swift",
                    "func f(t: Task<Int, Never>) { Task { _ = await t.result; await save() } }"
                ),
                .passes(
                    "executable target",
                    at: Lint.Place(
                        "Sources/Concurrency Tool/Save.swift",
                        beside: Lint.Place.Surroundings(files: [
                            "Sources/Concurrency Tool/main.swift": "run()"
                        ])
                    ),
                    "func f() { Task { await save() } }"
                ),
                .passes(
                    "in tests",
                    at: "Tests/Concurrency Consumer Tests/Save.swift",
                    "func f() { Task { await save() } }"
                ),
            ]
        )
    }
}
