#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Concurrency

    extension `Lint.Rule Tests` {
        @Suite struct `retained self in task loop Tests` {
            static func findings(_ source: Swift::String) -> Swift::Int {
                `Lint.Rule Tests`.findings(Lint.Rule.`retained self in task loop`, source)
            }

            @Test func `a strong rebinding before a loop is a finding`() {
                #expect(
                    Self.findings(
                        """
                        func f() {
                            task = Task { [weak self] in
                                guard let self else { return }
                                for await value in stream { self.apply(value) }
                            }
                        }
                        """
                    ) == 1
                )
                #expect(
                    Self.findings("func f() { Task.immediate { [weak self] in guard let self = self else { return }; while true { self.tick() } } }") == 1
                )
                #expect(
                    Self.findings("func f() { Task { [weak self] in let strongSelf = self; for try await v in s { strongSelf?.apply(v) } } }") == 1
                )
                #expect(Self.findings("func f() { Task { [weak self] in if let self { for await v in s { self.apply(v) } } } }") == 1)
            }

            @Test func `a rebinding per iteration, a plain loop and a strong capture are not`() {
                #expect(
                    Self.findings("func f() { Task { [weak self] in for await v in s { guard let self else { return }; self.apply(v) } } }") == 0
                )
                #expect(Self.findings("func f() { Task { [weak self] in guard let self else { return }; for v in items { self.apply(v) } } }") == 0)
                #expect(Self.findings("func f() { Task { [weak self] in guard let self else { return }; await self.load() } }") == 0)
                #expect(Self.findings("func f() { Task { guard let model else { return }; for await v in s { model.apply(v) } } }") == 0)
                #expect(Self.findings("func f() { run { [weak self] in guard let self else { return }; for await v in s { self.apply(v) } } }") == 0)
            }

            @Test func `the rule's controls hold`() {
                for outcome in Lint.Rule.`retained self in task loop`.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }
    }

    extension `Lint.Rule Tests`.`retained self in task loop Tests` {
        @Test func `the closure may be an argument, and self may be bound beside other conditions`() {
            #expect(Self.findings("Task(operation: { [weak self] in guard let self else { return }; for await x in xs { use(x) } })") == 1)
            #expect(Self.findings("Task { [weak self] in guard ready, let self else { return }; for await x in xs { use(x) } }") == 1)
            #expect(Self.findings("Task { [weak self] in guard ready else { return }; for await x in xs { self?.use(x) } }") == 0)
        }

        @Test func `an if that binds self around the loop holds it as long`() {
            #expect(Self.findings("Task { [weak self] in if let self { while true { await step() } } }") == 1)
            #expect(Self.findings("Task { [weak self] in if let strong = self { for await x in xs { strong.use(x) } } }") == 1)
            #expect(Self.findings("Task { [weak self] in if ready { for await x in xs { self?.use(x) } } }") == 0)
            #expect(Self.findings("Task { [weak self] in if let self { use(self) } }") == 0)
        }
    }
#endif
