#if Check
    import JSON
    import Lint_Check
    import Testing
    import Version

    @Suite struct `Lint.Check.Profile Tests` {
        typealias Profile = Lint.Check.Profile

        static func rule(_ token: Swift.String, of engine: Swift.String) -> Lint.Check.Rule.ID { .init(engine: .init(engine), token: token) }

        static func engine(_ id: Swift.String, rules: [Lint.Check.Rule.ID] = []) -> Profile.Engine {
            .init(
                id: .init(id),
                executable: "/bin/\(id)",
                tool: .init("aa"),
                environment: ["B": "2", "A": "1"],
                artifactKinds: [.swift, .configuration],
                rules: rules,
                configuration: .init(digest: .init("bb"), path: "/repo/lint.yml")
            )
        }

        static func form(_ id: Swift.String, rules: Swift.String = "") -> Swift.String {
            #"{"artifactKinds":["configuration","swift"],"configuration":"bb","configurationPath":"/repo/lint.yml","environment":{"A":"1","B":"2"},"#
                + #""executable":"/bin/\#(id)","id":"\#(id)","rules":[\#(rules)],"tool":"aa"}"#
        }

        static let form = #"{"engines":[\#(form("a")),\#(form("b"))],"revision":"7","schema":2}"#

        static let profile = Profile(revision: .init("7"), engines: [engine("b"), engine("a")])

        @Test func `a profile has one written form, and is read back from it`() throws {
            #expect(try Profile.serialize(Self.profile).serialize(keys: .sorted) == Self.form)
            #expect(try Profile(jsonString: Self.form) == Self.profile)
        }

        @Test func `the digest of a profile is the SHA-256 of its written form, whatever the order of its engines`() throws {
            #expect(try Self.profile.digest == .init(NIST.FIPS.`180`.SHA256.digest(Self.form.utf8.map(Byte.init(_:))).hex))
            #expect(try Profile(revision: .init("7"), engines: [Self.engine("a"), Self.engine("b")]).digest == Self.profile.digest)
            #expect(try Profile(revision: .init("8"), engines: Self.profile.engines).digest != Self.profile.digest)
        }

        @Test func `the shape of a profile names every member it is written with`() {
            func object(_ members: (Swift.String, JSON.Shape)...) -> JSON.Shape { .object(members.map { .init(key: $0, shape: $1, isRequired: true) }) }
            let engine = object(
                ("id", .string),
                ("executable", .string),
                ("tool", .string),
                ("configuration", .string),
                ("configurationPath", .string),
                ("environment", .dictionary(.string)),
                ("artifactKinds", .array(Lint.Check.Artifact.Kind.shape)),
                ("rules", .array(object(("engine", .string), ("token", .string))))
            )
            #expect(Profile.shape == object(("schema", .integer), ("revision", .string), ("engines", .array(engine))))
        }

        @Test func `a profile of another schema is refused`() {
            #expect(throws: JSON.Error.typeMismatch(expected: "source profile schema 2", got: "other schema")) {
                try Profile(jsonString: Self.form.replacing(#""schema":2"#, with: #""schema":3"#))
            }
        }

        @Test func `a configuration path that cannot be is refused`() {
            #expect(throws: JSON.Error.self) { try Profile(jsonString: Self.form.replacing("/repo/lint.yml", with: "")) }
        }

        @Test func `the rules of an engine are in the order of their engine, then of their names`() {
            let rules = [Self.rule("a", of: "x"), Self.rule("b", of: "x"), Self.rule("a", of: "y")]
            #expect(Self.engine("a", rules: rules.reversed()).rules == rules)
        }

        @Test func `a receipt names the digest of its profile and its tools in the order of their names`() throws {
            let receipt = Profile.Receipt(profile: .init("cc"), tools: [Self.engine("b"), Self.engine("a")])
            let form = #"{"profile":"cc","tools":[\#(Self.form("a")),\#(Self.form("b"))]}"#
            #expect(try Profile.Receipt.serialize(receipt).serialize(keys: .sorted) == form)
            #expect(try Profile.Receipt(jsonString: form) == receipt)
        }
    }
#endif
