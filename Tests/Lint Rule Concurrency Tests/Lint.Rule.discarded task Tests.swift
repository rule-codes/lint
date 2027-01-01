#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import Testing

    @testable import Lint_Rule_Concurrency

    extension `Lint.Rule Tests` {
        @Suite struct `discarded task Tests` {
            static func findings(
                _ source: Swift::String,
                file: Swift::String = "Sources/Consumer/File.swift",
                files: [Swift::String: Swift::String] = [:]
            ) -> Swift::Int {
                `Lint.Rule Tests`.findings(Lint.Rule.`discarded task`, source, file: file, files: files)
            }

            @Test func `a task whose value is discarded is a finding`() {
                #expect(Self.findings("func f() { Task { await save() } }") == 1)
                #expect(Self.findings("func f() { Task(priority: .low) { await save() }; log() }") == 1)
                #expect(Self.findings("func f() { Task.immediate { await save() } }") == 1)
                #expect(Self.findings("func f() { _ = Task { await save() } }") == 1)
                #expect(Self.findings("final class C { deinit { Task { await wake() } } }") == 1)
                #expect(Self.findings("final class C { deinit { let items = items; Task { for item in items { await close(item) } } } }") == 1)
                #expect(
                    Self.findings(
                        "func f() async { await withTaskCancellationHandler { await run() } onCancel: { Task { await wake() } } }"
                    ) == 1
                )
                #expect(
                    Self.findings("func f() async { await withTaskCancellationHandler(operation: { }, onCancel: { Task { await wake() } }) }") == 1
                )
            }

            @Test func `a kept, awaited or returned task is not`() {
                #expect(Self.findings("func f() { saveTask = Task { await save() } }") == 0)
                #expect(Self.findings("func f() async { let t = Task { await save() }; await t.value }") == 0)
                #expect(Self.findings("func f() async { await withTaskGroup(of: Void.self) { group in group.addTask { } } }") == 0)
                #expect(Self.findings("func f() -> Task<Void, Never> { Task { await save() } }") == 0)
                #expect(Self.findings("let tasks = items.map { item in Task { await save(item) } }") == 0)
                #expect(Self.findings("var task: Task<Void, Never> { Task { await save() } }") == 0)
            }

            @Test func `a task that only waits for another one is not`() {
                #expect(Self.findings("func f() { Task(priority: priority) { _ = await task.result } }") == 0)
                #expect(Self.findings("func f() { Task { _ = try? await task.value } }") == 0)
                #expect(Self.findings("func f() { _ = Task.immediate(operation: { _ = await self.task.result }) }") == 0)
                #expect(Self.findings("func f() { Task { _ = await task.result; await save() } }") == 1)
                #expect(Self.findings("func f() { Task { _ = try await task.value } }") == 1)
                #expect(Self.findings("func f() { Task { _ = try! await task.value } }") == 1)
                #expect(Self.findings("func f() { Task { _ = await save() } }") == 1)
                #expect(Self.findings("func f() { Task { await task.result } }") == 1)
            }

            @Test func `tests and executable targets are not checked`() {
                #expect(Self.findings("func f() { Task { await save() } }", file: "Tests/Consumer Tests/File.swift") == 0)
                #expect(Self.findings("Task { await save() }", file: "Sources/Tool/main.swift") == 0)
                #expect(Self.findings("@main struct Tool { static func main() { Task { await save() } } }", file: "Sources/Tool/Tool.swift") == 0)
                #expect(
                    Self.findings(
                        "func f() { Task { await save() } }",
                        file: "Sources/Tool/Save.swift",
                        files: ["Sources/Tool/main.swift": "run()"]
                    ) == 0
                )
            }

            @Test func `the rule's controls hold`() {
                for outcome in Lint.Rule.`discarded task`.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }
    }

    extension `Lint.Rule Tests`.`discarded task Tests` {
        @Test func `an accessor returns its task, and a file's own statement drops it`() {
            #expect(Self.findings("var task: Task<Void, Never> { get { Task { await save() } } }") == 0)
            #expect(Self.findings("Task { await save() }") == 1)
            #expect(Self.findings("func f() { if ready { Task { await save() } } }") == 1)
            #expect(Self.findings("func f() -> Void { Task { await save() } }") == 1)
        }

        @Test func `a target is found by the directory below Sources, and a file straight in Sources has none`() {
            let source = "func f() { Task { await save() } }"
            #expect(Self.findings(source, file: "Sources/Save.swift", files: ["Sources/main.swift": "run()"]) == 1)
            #expect(Self.findings(source, file: "Sources/Tool/Deep/Down/Save.swift", files: ["Sources/Tool/main.swift": "run()"]) == 0)
            #expect(Self.findings(source, file: "Sources/Tool/Save.swift", files: ["Sources/Other/main.swift": "run()"]) == 1)
            #expect(Self.findings(source, file: "Sources/Old/Sources/Tool/Save.swift", files: ["Sources/Old/Sources/Tool/main.swift": "run()"]) == 0)
        }

        @Test func `a task a deinit or a cancellation starts wakes who waits, one in a function there does not`() {
            func wakes(_ source: Swift::String) -> [Swift::Bool] {
                `Concurrency Discarded Task`.findings(in: Parser.parse(source: source)).map(\.wakesWaiters)
            }
            #expect(wakes("final class C { deinit { Task { await wake() } } }") == [true])
            #expect(wakes("final class C { deinit { _ = Task { await wake() } } }") == [true])
            #expect(wakes("final class C { deinit { func f() { Task { await wake() } } } }") == [false])
            #expect(wakes("func f() { Task { await save() } }") == [false])
            #expect(wakes("Task { await save() }") == [false])
            #expect(wakes("let a = run { log(); Task { await save() } }") == [false])
            #expect(wakes("let a = run { } onCancel: { Task { await wake() } }") == [true])
        }

        @Test func `each finding says which of the two it is`() {
            let rule = Lint.Rule.`discarded task`
            for (source, name) in [("final class C { deinit { Task { await wake() } } }", "wake"), ("func f() { Task { await save() } }", "discarded")] {
                let found = rule.observe(Lint.Source.parsed(from: source, file: "Sources/Consumer/File.swift"), .warning).findings.map(\.message)
                #expect(found == [rule.definition?.rule.message(case: name) ?? ""], "\(name)")
            }
        }
    }
#endif
