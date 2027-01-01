public import Lint_Place

extension Lint.Definition {
    public static var `blocking call in async`: Self {
        Lint.Definition(
            Rule::Rule(
                "blocking call in async",
                statement: "a call that blocks its thread runs in an async context.",
                reason: "Under NonisolatedNonsendingByDefault an async function runs on its caller's actor, so this blocks the main "
                    + "actor when the caller is a view or a feature; under @concurrent it still holds a thread of the cooperative pool.",
                basis: .judgement(nil),
                fix: "hand the blocking work to a thread made for it in a synchronous closure, `try await Kernel.Thread.Pool.shared.run "
                    + "{ ... }` (swift-threads), and run tools with `Process.Spawn.run` (swift-process) inside it; or use the API's async "
                    + "form and await it.",
                check: .detector(
                    sees: "calls of known blocking names in async functions, closures and tasks; awaited calls and test targets are "
                        + "passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "function",
                    at: "Sources/Concurrency Consumer/Fetch.swift",
                    count: 2,
                    "func fetch() async -> Data { let d = pipe.fileHandleForReading.readDataToEndOfFile(); process.waitUntilExit(); "
                        + "return d }"
                ),
                .breach(
                    "file reads",
                    at: "Sources/Concurrency Consumer/Load.swift",
                    count: 4,
                    "func load() async throws -> Data { let a = try Data(contentsOf: url); let b = try String.init(contentsOf: url, "
                        + "encoding: .utf8); let c = try handle.read(upToCount: 16); let d = FileManager.default.contents(atPath: path); "
                        + "return a }"
                ),
                .passes(
                    "pool closure",
                    at: "Sources/Concurrency Consumer/Pooled.swift",
                    "func fetch() async throws -> Output { try await Kernel.Thread.Pool.shared.run { try "
                        + "Process.Spawn.run(configuration) } }"
                ),
                .passes(
                    "test",
                    at: "Tests/Concurrency Consumer Tests/Read Tests.swift",
                    "func read() async throws { let d = try Data(contentsOf: url) }"
                ),
                .passes(
                    "synchronous function",
                    at: "Sources/Concurrency Consumer/Synchronous.swift",
                    "func fetch() -> Data { process.waitUntilExit(); return Data() }"
                ),
            ]
        )
    }
}
