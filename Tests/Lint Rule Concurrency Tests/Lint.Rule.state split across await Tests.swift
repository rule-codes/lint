#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Concurrency

    extension `Lint.Rule Tests` {
        @Suite struct `state split across await Tests` {
            static func findings(_ body: Swift::String, members: Swift::String = "var count = 0\nvar frames: [Int] = []") -> Swift::Int {
                `Lint.Rule Tests`.findings(Lint.Rule.`state split across await`, "actor A {\n\(members)\nfunc f() async {\n\(body)\n} }")
            }

            @Test func `a write after an await of a value read before it is a finding`() {
                #expect(Self.findings("let n = count; await work(); count = n + 1") == 1)
                #expect(Self.findings("let n = self.count; await work(); self.count = n + 1") == 1)
                #expect(Self.findings("if count > 0 { await work() }; count = 0") == 1)
                #expect(Self.findings("let i = frames.count - 1; await load(); frames[i] = 2") == 1)
                #expect(Self.findings("guard !frames.isEmpty else { return }; await load(); frames = []") == 1)
            }

            @Test func `an index copied before an await is a finding`() {
                #expect(Self.findings("let i = frames.count - 1; await load(); use(frames[i])") == 1)
                #expect(Self.findings("let i = frames.count - 1; await load(); let j = frames.count; use(frames[i])") == 0)
            }

            @Test func `a synchronous step and a re-read are not`() {
                #expect(Self.findings("count += 1; await work()") == 0)
                #expect(Self.findings("await work(); let n = count; count = n + 1") == 0)
                #expect(Self.findings("let n = count; await work(); count = count + n") == 0)
                #expect(Self.findings("let n = count; count = n + 1; await work(); count = 0") == 0)
                #expect(Self.findings("await work(); count = 0") == 0)
                #expect(Self.findings("let n = count; Task { await work(); count = n }") == 0)
            }

            @Test func `a parameter or local of the same name is not state`() {
                #expect(Self.findings("var count = 0; let n = count; await work(); count = n") == 0)
            }

            @Test func `nonisolated methods, classes and isolated parameters`() {
                #expect(
                    `Lint.Rule Tests`.findings(
                        Lint.Rule.`state split across await`,
                        "final class C { var count = 0\nfunc f() async { let n = count; await work(); count = n + 1 } }"
                    ) == 0
                )
                #expect(
                    `Lint.Rule Tests`.findings(
                        Lint.Rule.`state split across await`,
                        "actor A { var count = 0 }\nextension A { func f() async { let n = count; await work(); count = n + 1 } }"
                    ) == 1
                )
                #expect(
                    `Lint.Rule Tests`.findings(
                        Lint.Rule.`state split across await`,
                        "func f(_ a: isolated A) async { let n = a.count; await work(); a.count = n + 1 }"
                    ) == 1
                )
            }

            @Test func `the rule's controls hold`() {
                for outcome in Lint.Rule.`state split across await`.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }
    }

    extension `Lint.Rule Tests`.`state split across await Tests` {
        @Test func `only what an actor stores and may change is state`() {
            let split = "let n = count; await work(); count = n + 1"
            #expect(Self.findings(split, members: "static var count = 0") == 0)
            #expect(Self.findings(split, members: "let count = 0") == 0)
            #expect(Self.findings(split, members: "var (count, other) = (0, 1)") == 0)
            #expect(Self.findings(split, members: "var count: Int { get { 0 } set {} }") == 0)
            #expect(Self.findings(split, members: "var count: Int { 0 }") == 0)
            #expect(Self.findings(split, members: "var count = 0 { didSet { log() } }") == 1)
        }

        @Test func `each turn of an awaited loop is an await`() {
            #expect(Self.findings("let n = count; for await item in items { count = n + item }") == 1)
            #expect(Self.findings("let n = count; for item in items { count = n + item }") == 0)
            #expect(Self.findings("for await item in items { count += item }") == 0)
            #expect(Self.findings("for await item in stream(count) { count = item }") == 1)
            #expect(Self.findings("for await item in items { count = 0; use(count); await work() }") == 0)
        }

        @Test func `a value copied through another is as old as its source`() {
            #expect(Self.findings("let j = if ready { let i = frames.count; i } else { 0 }; await load(); use(frames[j])") == 1)
            #expect(Self.findings("let (i, j) = (frames.count, 0); await load(); use(frames[i])") == 0)
            #expect(Self.findings("let i = frames.count; let j = 0; await load(); use(frames[j])") == 0)
            #expect(Self.findings("var i = frames.count; i = 0; await load(); use(frames[0])") == 0)
            #expect(Self.findings("let j = if frames.isEmpty { let k = 0; k } else { 1 }; await load(); use(frames[j])") == 1)
            #expect(Self.findings("let i = await load(frames.count); use(frames[i])") == 0)
        }

        @Test func `a write to a part of the state is a write to it`() {
            let members = "var place = Place()\nvar frames: [Int] = []"
            #expect(Self.findings("let x = place.x; await work(); place.x = x + 1", members: members) == 1)
            #expect(Self.findings("let x = place.x; await work(); self.place.x = x + 1", members: members) == 1)
            #expect(Self.findings("let x = place.x; await work(); place.x += 1", members: members) == 0)
            #expect(Self.findings("let x = place.x; await work(); other.x = x + 1", members: members) == 0)
            #expect(Self.findings("let x = frames.count; await work(); make().x = x", members: members) == 0)
            #expect(Self.findings("if frames[0] > 0 { await work() }; frames[0] = 1", members: members) == 1)
        }

        @Test func `what stands inside an await, an index or a target is read too`() {
            #expect(Self.findings("await work(count); count = 0") == 1)
            #expect(Self.findings("use(frames[0]); await work(); frames = []") == 1)
            #expect(Self.findings("frames[count] = 1; await work(); count = 0") == 1)
            #expect(Self.findings("make(count).x = 1; await work(); count = 0") == 1)
            #expect(Self.findings("let i = count; await load(); frames[i] = 2") == 1)
            #expect(Self.findings("count += 1; await work(); count = 0") == 0)
        }

        @Test func `a function without a body, outside an actor or not isolated to it splits nothing`() {
            let rule = Lint.Rule.`state split across await`
            let body = "{ let n = count; await work(); count = n + 1 }"
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0\nfunc f() async \(body) }") == 1)
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0\nstatic func f() async \(body) }") == 0)
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0\nnonisolated func f() async \(body) }") == 0)
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0\npublic func f() async \(body) }") == 1)
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0\nfunc f(count: Int) async \(body) }") == 0)
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0\nfunc f(other: Int) async \(body) }") == 1)
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0\nfunc f(_ count: Int) async \(body) }") == 0)
            #expect(`Lint.Rule Tests`.findings(rule, "actor A { var count = 0 }\nfunc f() async \(body)") == 0)
            #expect(`Lint.Rule Tests`.findings(rule, "protocol P { func f() async }") == 0)
        }

        @Test func `an isolated parameter carries its own state and nobody else's`() {
            let rule = Lint.Rule.`state split across await`
            #expect(`Lint.Rule Tests`.findings(rule, "func f(a: isolated A) async { let n = a.count; await work(); a.count = n + 1 }") == 1)
            #expect(`Lint.Rule Tests`.findings(rule, "func f(a: isolated A) async { let n = b.count; await work(); b.count = n + 1 }") == 0)
            #expect(`Lint.Rule Tests`.findings(rule, "func f(a: isolated A) async { let n = count; await work(); count = n + 1 }") == 0)
            #expect(`Lint.Rule Tests`.findings(rule, "func f(a: inout A) async { let n = a.count; await work(); a.count = n + 1 }") == 0)
        }
    }
#endif
