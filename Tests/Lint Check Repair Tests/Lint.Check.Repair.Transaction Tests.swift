#if Check
    import Git
    import Lint_Check
    import Synchronization
    import Testing

    @testable import Lint_Check_Repair

    extension Lint.Check.Repair.Transaction {
        @Suite struct Test {
            typealias Operation = Lint.Check.Repair.Operation
            typealias Postcondition = Lint.Check.Repair.Postcondition

            static func member(
                _ operations: [Operation],
                _ postconditions: [Postcondition] = [],
                refusals: [Lint.Check.Repair.Refusal] = [],
                subject: Lint.Check.Subject.Binding? = nil,
                profile: Lint.Check.Profile.Digest = Fixture.profile,
                sources: Lint.Check.Files.Digest = Fixture.sources,
                on memory: Fixture.Memory
            ) throws -> Lint.Check.Repair.Transaction.Member {
                let fixture = try Fixture.subject.binding
                return .init(
                    plan: .init(
                        subject: fixture,
                        profile: Fixture.profile,
                        sources: Fixture.sources,
                        operations: operations,
                        refusals: refusals,
                        postconditions: postconditions
                    ),
                    subject: subject ?? fixture,
                    profile: profile,
                    sources: sources,
                    files: memory.disk
                )
            }

            static func apply(_ members: [Lint.Check.Repair.Transaction.Member]) -> Lint.Check.Reason? {
                Fixture.reason(Lint.Check.Repair.Transaction().apply(members))
            }

            static let rewrite = Operation.rewrite(path: "A.swift", expected: Fixture.digest("a"), replacement: Fixture.bytes("new"))

            @Test func `each kind of operation is carried out and its result is checked`() throws {
                let memory = Fixture.Memory(["A.swift": Fixture.bytes("a"), "B.swift": Fixture.bytes("b"), "C.swift": Fixture.bytes("c")])
                let reason = try Self.apply([
                    Self.member(
                        [
                            Self.rewrite,
                            .create(path: "New.swift", contents: Fixture.bytes("n")),
                            .move(from: "B.swift", to: "Moved.swift", expected: Fixture.digest("b")),
                            .delete(path: "C.swift", expected: Fixture.digest("c")),
                        ],
                        [
                            .file(path: "A.swift", digest: Fixture.digest("new")), .file(path: "Moved.swift", digest: Fixture.digest("b")),
                            .absent(path: "B.swift"), .absent(path: "C.swift"),
                        ],
                        on: memory
                    )
                ])
                #expect(reason == nil)
                #expect(memory.texts == ["A.swift": "new", "New.swift": "n", "Moved.swift": "b"])
            }

            @Test(arguments: [
                (Operation.rewrite(path: "B.swift", expected: Fixture.digest("x"), replacement: []), "stale-file", "B.swift"),
                (.rewrite(path: "No.swift", expected: "", replacement: []), "missing", "No.swift"),
                (.create(path: "B.swift", contents: []), "create-collision", "B.swift"),
                (.move(from: "B.swift", to: "C.swift", expected: Fixture.digest("b")), "move-collision", "C.swift"),
                (.move(from: "No.swift", to: "To.swift", expected: ""), "missing", "No.swift"),
                (.move(from: "B.swift", to: "To.swift", expected: Fixture.digest("x")), "stale-file", "B.swift"),
                (.delete(path: "B.swift", expected: Fixture.digest("x")), "stale-file", "B.swift"),
                (.delete(path: "No.swift", expected: ""), "missing", "No.swift"),
                (.rewrite(path: "B.swift", expected: Fixture.digest("b"), replacement: Fixture.bytes("r")), "refused", "write B.swift r"),
                (.create(path: "New.swift", contents: Fixture.bytes("r")), "refused", "write New.swift r"),
                (.move(from: "B.swift", to: "Refused.swift", expected: Fixture.digest("b")), "refused", "move B.swift Refused.swift"),
                (.delete(path: "C.swift", expected: Fixture.digest("c")), "refused", "delete C.swift"),
            ])
            func `an operation that cannot be carried out takes back what was done before it`(
                _ operation: Operation,
                _ code: Swift.String,
                _ detail: Swift.String
            ) throws {
                let files = ["A.swift": Fixture.bytes("a"), "B.swift": Fixture.bytes("b"), "C.swift": Fixture.bytes("c")]
                let memory = Fixture.Memory(
                    files,
                    refusing: ["write B.swift r", "write New.swift r", "move B.swift Refused.swift", "delete C.swift"]
                )
                #expect(try Self.apply([Self.member([Self.rewrite, operation], on: memory)]) == .init(code: code, detail: detail))
                #expect(memory.files.withLock { $0 } == files)
            }

            @Test func `a result that is not the promised one takes back every kind of operation`() throws {
                let operations: [Operation] = [
                    Self.rewrite, .create(path: "New.swift", contents: Fixture.bytes("n")),
                    .move(from: "B.swift", to: "Moved.swift", expected: Fixture.digest("b")),
                ]
                for (postcondition, detail) in [
                    (Postcondition.file(path: "A.swift", digest: "x"), "digest mismatch at rule-codes/example:A.swift"),
                    (.absent(path: "A.swift"), "file exists at rule-codes/example:A.swift"),
                ] {
                    let memory = Fixture.Memory()
                    #expect(
                        try Self.apply([Self.member(operations, [postcondition], on: memory)]) == .init(code: "postcondition", detail: detail)
                    )
                    #expect(memory.texts == ["A.swift": "a", "B.swift": "b"])
                }
                let memory = Fixture.Memory()
                #expect(
                    try Self.apply([
                        Self.member([.delete(path: "A.swift", expected: Fixture.digest("a"))], [.file(path: "A.swift", digest: "")], on: memory)
                    ]) == .init(code: "missing", detail: "A.swift")
                )
                #expect(memory.texts == ["A.swift": "a", "B.swift": "b"])
            }

            @Test func `a way back that fails is said together with its cause`() throws {
                let memory = Fixture.Memory(refusing: ["write A.swift a"])
                #expect(
                    try Self.apply([Self.member([Self.rewrite, .create(path: "B.swift", contents: [])], on: memory)])
                        == .init(code: "rollback", detail: "B.swift; rollback: write A.swift a")
                )
            }

            @Test func `a plan made for something else changes nothing`() throws {
                let memory = Fixture.Memory()
                let other = try Lint.Check.Subject(identity: "other", root: "/", artifacts: []).binding
                #expect(Self.apply([]) == .init(code: "empty-transaction", detail: "no repair subjects"))
                #expect(
                    try Self.apply([Self.member([Self.rewrite], subject: other, on: memory)]) == .init(code: "stale-subject", detail: "other")
                )
                #expect(
                    try Self.apply([Self.member([Self.rewrite], profile: .init("p"), on: memory)]) == .init(code: "stale-profile", detail: "p")
                )
                #expect(
                    try Self.apply([Self.member([Self.rewrite], sources: .init("s"), on: memory)]) == .init(code: "stale-sources", detail: "s")
                )
                #expect(
                    try Self.apply([Self.member([Self.rewrite], refusals: [.init(.init(code: "c", detail: "d"))], on: memory)])
                        == .init(code: "repair-refusal", detail: "d")
                )
                #expect(
                    try Self.apply([Self.member([Self.rewrite, .create(path: "A.swift", contents: [])], on: memory)])
                        == .init(code: "path-collision", detail: "A.swift")
                )
                #expect(
                    try Self.apply([Self.member([Self.rewrite], on: memory), Self.member([], on: memory)])
                        == .init(code: "duplicate-subject", detail: "rule-codes/example")
                )
                #expect(memory.log.withLock { $0 }.isEmpty)
            }
        }
    }
#endif
