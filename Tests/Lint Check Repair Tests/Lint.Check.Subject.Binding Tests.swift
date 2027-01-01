#if Check
    import JSON
    import NIST_FIPS_180
    import Lint_Check
    import Testing

    @testable import Lint_Check_Repair

    extension Lint.Check.Subject.Binding {
        @Suite struct Test {
            static let hex = Swift.String(repeating: "0a", count: 32)

            @Test func `a binding is written as its identity and its digest, and read back`() throws {
                let binding = Lint.Check.Subject.Binding(identity: "a/b", digest: try #require(.init(hex: Self.hex)))
                let json = try Lint.Check.Subject.Binding.serialize(binding).serialize(keys: .sorted)
                #expect(json == #"{"digest":"\#(Self.hex)","identity":"a/b"}"#)
                #expect(try Lint.Check.Subject.Binding(json: JSON.parse(json)) == binding)
            }

            @Test func `the shape is an object of two texts`() {
                guard case .object(let members) = Lint.Check.Subject.Binding.coder.shape else {
                    Issue.record("the shape is no object")
                    return
                }
                #expect(members.map(\.key) == ["identity", "digest"])
                #expect(members.map(\.shape) == [.string, .string])
            }

            @Test func `a digest that is no hex text is refused`() {
                #expect(throws: JSON.Error.self) {
                    try Lint.Check.Subject.Binding(json: JSON.parse(#"{"digest":"xyz","identity":"a/b"}"#))
                }
            }

            @Test func `a binding follows the contents of the subject`() throws {
                let other = Lint.Check.Subject(identity: Fixture.subject.identity, root: "/repo", artifacts: [])
                let followed = try other.binding
                let fixture = try Fixture.subject.binding
                #expect(followed.identity == fixture.identity)
                #expect(followed != fixture)
            }
        }
    }
#endif
