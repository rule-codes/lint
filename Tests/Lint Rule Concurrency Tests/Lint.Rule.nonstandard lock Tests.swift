#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Concurrency

    extension `Lint.Rule Tests` {
        @Suite struct `nonstandard lock Tests` {
            static let rule = Lint.Rule.`nonstandard lock`

            static func findings(_ source: Swift::String, file: Swift::String = "Sources/Consumer/File.swift") -> [Diagnostic.Record] {
                rule.observe(Lint.Source.parsed(from: source, file: Lint.Source.Name(file)), .warning).findings
            }

            @Test func `a stored lock other than Mutex and Lock is a finding`() {
                #expect(
                    Self.findings("final class C { let state: Async.Mutex<State> }").map(\.message)
                        == [Self.rule.definition?.rule.message() ?? ""]
                )
                #expect(Self.findings("final class C { let state = Async.Mutex(State()) }").count == 1)
                #expect(Self.findings("final class C { let state = Async.Mutex<State>.init(State()) }").count == 1)
                #expect(Self.findings("struct S { let state: Ownership.Mutable<Async.Mutex<State>>.Unchecked }").count == 1)
                #expect(Self.findings("final class C { var state: Async.Mutex<State>? }").count == 1)
                #expect(Self.findings("let shared = Async.Mutex(0)").count == 1)
                #expect(Self.findings("enum E { static let shared = Async.Mutex(0) }").count == 1)
                #expect(
                    Self.findings("final class C { let lock = NSLock() }").map(\.message)
                        == [Self.rule.definition?.rule.message(case: "bare lock") ?? ""]
                )
                #expect(Self.findings("final class C { let lock = OSAllocatedUnfairLock(initialState: 0) }").count == 1)
            }

            @Test func `a semaphore of one permit stored as a lock is a finding`() {
                #expect(Self.findings("final class C { let gate = DispatchSemaphore(value: 1) }").count == 1)
                #expect(Self.findings("final class C { let gate: DispatchSemaphore\ninit() { self.gate = DispatchSemaphore(value: 1) } }").count == 1)
                #expect(Self.findings("final class C { let gate: DispatchSemaphore\ninit() { gate = DispatchSemaphore(value: 0) } }").isEmpty)
                #expect(Self.findings("final class C { let gate = DispatchSemaphore(value: 0) }").isEmpty)
            }

            @Test func `a generic class that only boxes a lock is a finding`() {
                #expect(
                    Self.findings("final class Shared<Value>: Sendable { let mutex: Mutex<Value> }").map(\.message)
                        == [Self.rule.definition?.rule.message(case: "box") ?? ""]
                )
                #expect(Self.findings("final class Shared<Value> { private let lock = Lock<Value>(value)\nfunc read() {} }").count == 1)
                #expect(
                    Self.findings(
                        "final class Shared<Value: Sendable> { let mutex: Mutex<Value>\nvar value: Value { mutex.withLock { $0 } } }",
                        file: "Sources/Consumer Test Support/Shared.swift"
                    ).count == 1
                )
                #expect(Self.findings("final class Shared<Value> { let mutex: Async.Mutex<Value> }").count == 2)
            }

            @Test func `Mutex, Lock, a class with other state and a local are not`() {
                #expect(Self.findings("final class C { let state = Lock(State())\nlet count: Mutex<Int> }").isEmpty)
                #expect(Self.findings("final class C { let count: Synchronization.Mutex<Int> }").isEmpty)
                #expect(Self.findings("final class Channel<Element> { let state: Mutex<State> }").isEmpty)
                #expect(Self.findings("final class Cache<Key, Value> { let state: Mutex<[Key: Value]> }").isEmpty)
                #expect(Self.findings("final class Shared<Value> { let mutex: Mutex<Value>\nlet name: String }").isEmpty)
                #expect(Self.findings("struct Shared<Value>: ~Copyable { let mutex: Mutex<Value> }").isEmpty)
                #expect(Self.findings("final class Shared { let mutex: Mutex<Int> }").isEmpty)
                #expect(Self.findings("struct S { let mutex: Kernel.Thread.Mutex }").isEmpty)
                #expect(Self.findings("func f() { let state = Async.Mutex(0) }").isEmpty)
                #expect(Self.findings("struct S { var state: Async.Mutex<Int> { fatalError() } }").isEmpty)
                #expect(Self.findings("final class C { let state: Async.Mutex<Int> }", file: "Tests/Consumer Tests/File.swift").count == 1)
            }

            @Test func `a recursive lock is a finding`() {
                for source in [
                    "final class C { let lock: NSRecursiveLock }",
                    "final class C { let lock = NSRecursiveLock() }",
                    "public final class C { public let lock = Foundation.NSRecursiveLock() }",
                ] {
                    #expect(Self.findings(source).map(\.message) == [Self.rule.definition?.rule.message(case: "recursive lock") ?? ""])
                }
            }

            @Test func `the rule's controls hold`() {
                for outcome in Self.rule.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }
    }

    extension `Lint.Rule Tests`.`nonstandard lock Tests` {
        @Test(arguments: [
            "var lock: NSLock!", "var locks: [NSLock] = []", "var locks: [String: NSLock] = [:]", "var pair: (NSLock, Int)",
            "var lock: sending NSLock", "var box: Wrapper<Foundation.NSLock>", "var lock: Pool<Int>.Wrapper<NSLock>",
        ])
        func `a lock inside another type is still a stored lock`(member: Swift::String) {
            #expect(Self.findings("final class C { \(member) }").count == 1, "\(member)")
        }

        @Test(arguments: [
            "let lock: pthread_mutex_t", "let lock: Synchronizer.Blocking", "let lock: Lock.Spin", "let lock: Thread.Condition",
            "let lock: Custom.Mutex<Int>", "let lock: [Int].Mutex", "let lock: Lock", "let lock = Lock(a, b)", "let lock = Lock(value: 1)",
            "let gate = AsyncSemaphore(value: 1)", "let gate = AsyncSemaphore(value: 2)", "let gate = AsyncSemaphore(value: count)",
            "let gate = AsyncSemaphore(value: 1, name: 2)", "let value = make()()", "let value = init(1)", "let value = (a, b).count(1)",
            "let gate = Gate(value: 1)", "let gate = DispatchSemaphore(value: count)",
            "let gate = DispatchSemaphore(value: 1, name: 2)", "let lock: () -> Void",
        ])
        func `a primitive, a lock with another owner and a call that is no lock are left to other rules`(member: Swift::String) {
            #expect(Self.findings("final class C { \(member) }").count == 0, "\(member)")
        }

        @Test func `the initializer may be written out`() {
            #expect(Self.findings("final class C { let lock = NSLock.init() }").count == 1)
            #expect(Self.findings("final class C { let lock = Foundation.NSRecursiveLock() }").count == 1)
        }

        @Test func `a semaphore with one permit is a lock, also when the initializer of its type sets it`() {
            #expect(Self.findings("final class C { let gate = DispatchSemaphore(value: 1) }").count == 1)
            #expect(Self.findings("final class C { let gate: DispatchSemaphore\ninit() { gate = DispatchSemaphore(value: 1) } }").count == 1)
            #expect(Self.findings("final class C { let gate: DispatchSemaphore\ninit() { self.gate = DispatchSemaphore(value: 1) } }").count == 1)
            #expect(Self.findings("final class C { let gate: DispatchSemaphore\ninit() { gate = DispatchSemaphore(value: 4) } }").count == 0)
            #expect(Self.findings("final class C { let gate: AsyncSemaphore\ninit() { gate = AsyncSemaphore(value: 1) } }").count == 0)
            #expect(Self.findings("let gate: DispatchSemaphore").count == 0)
        }

        @Test func `only what is stored counts`() {
            #expect(Self.findings("final class C { var lock: NSLock { NSLock() } }").count == 0)
            #expect(Self.findings("final class C { var lock: NSLock { get { NSLock() } } }").count == 0)
            #expect(Self.findings("final class C { var lock: NSLock = .init() { didSet { log() } } }").count == 1)
            #expect(Self.findings("func f() { let lock = NSLock() }").count == 0)
            #expect(Self.findings("let work = { let lock = NSLock() }").count == 0)
        }

        @Test func `a lock at the top of a file counts, also under a condition`() {
            #expect(Self.findings("let lock = NSLock()").count == 1)
            #expect(Self.findings("#if DEBUG\n#if os(macOS)\nlet lock = NSLock()\n#endif\n#endif").count == 1)
            #expect(Self.findings("func f() {\n#if DEBUG\nlet lock = NSLock()\n#endif\n}").count == 0)
        }

        @Test func `a generic class whose only state is a lock around its parameter is a box`() {
            #expect(Self.findings("final class Box<Value> { let lock: Mutex<Value> }").count == 1)
            #expect(Self.findings("final class Box<Value> { let lock = Mutex<Value>(start) }").count == 1)
            #expect(Self.findings("final class Box<Value> { let lock: Mutex<Int> }").count == 0)
            #expect(Self.findings("final class Box<Value> { let lock: Mutex<[Value]> }").count == 0)
            #expect(Self.findings("final class Box<Value> { let lock = Mutex(0) }").count == 0)
            #expect(Self.findings("final class Box<Value> { let lock: Mutex<Value>\nvar count = 0 }").count == 0)
            #expect(Self.findings("final class Box<Value> { static let shared = 1\nlet lock: Mutex<Value> }").count == 1)
        }
    }
#endif
