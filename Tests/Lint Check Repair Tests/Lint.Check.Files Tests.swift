#if Check
    import Git
    import Testing

    @testable import Lint_Check_Repair

    extension Lint.Check.Files {
        @Suite struct Test {
            @Test func `the digest of files follows their paths and contents, never their order`() {
                let a = Lint.Check.Repair.Staged.File(path: "A.swift", contents: Fixture.bytes("a"))
                let b = Lint.Check.Repair.Staged.File(path: "B.swift", contents: Fixture.bytes("b"))
                let digest = Lint.Check.Files.digest([a, b])
                #expect(Lint.Check.Files.digest([b, a]) == digest)
                #expect(Lint.Check.Files.digest([.init(path: "A.swift", contents: b.contents), .init(path: "B.swift", contents: a.contents)]) != digest)
                #expect(Lint.Check.Files.digest([]).hex == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
                #expect(Lint.Check.Files.digest([a]).hex == "5d200f079ba8f514de8e412604dfeb36b1a130c3a6af2f9e111881ca5d671072")
            }
        }
    }
#endif
