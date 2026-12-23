import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Concurrency

    @Suite struct `Lint.Rule.Concurrency.Closures Tests` {

        private static func count(_ rule: Lint.Rule, in source: Swift::String, file: Lint.Source.Name = "Sources/Test/Test.swift") -> Swift::Int {
            rule.observe(Lint.Source.parsed(from: source, file: file), .warning).findings.count
        }

        @Test(arguments: [
            ("func run() { perform { Thread.sleep(forTimeInterval: 1); await tick() } }", 1),
            ("func run() { perform { Thread.sleep(forTimeInterval: 1); perform { await tick() } } }", 0),
            ("func run() { perform { Thread.sleep(forTimeInterval: 1); func inner() async { await tick() } } }", 0),
        ])
        func `a closure is asynchronous by its own await, not by one inside it`(source: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`blocking call in async`, in: source) == count)
        }

        @Test(arguments: [("group.wait()", 1), ("group.wait(5)", 0)])
        func `a wait blocks when its arguments are those of a blocking wait`(call: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`blocking call in async`, in: "func run() async { \(call) }") == count)
        }
    }
#endif
