import File_System
import Lint_Place
import Testing

@testable import Lint

enum `Lint.Profile Tests` {}

extension `Lint.Profile Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Profile Tests`.Test.Unit {
    @Test
    func `explicit profile selects the complete baked inventory`() throws {
        let known = Self.rule("known")
        let other = Self.rule("other")
        let profile = try Lint.Profile(
            bundle: "gamma",
            rules: [known.rule.id, other.rule.id]
        )

        #expect(
            try profile.select(from: [known, other]).map(\.rule.id)
                == [known.rule.id, other.rule.id]
        )
    }

    @Test
    func `schema two parses and applies a neutral declared target`() throws {
        let known = Self.rule("known")
        let profile = try Self.read(
            key: "schema-two",
            applicability: """
                [{"rule":"known","excludedTargets":[{"identity":"Declared Standard","sourceRoot":"Sources/Declared Standard/"}]}]
                """
        )

        let selected = try profile.select(from: [known])
        #expect(selected.count == 1)
        #expect(selected[0].rule.controls.count == known.rule.controls.count + 4)

        let root = try Self.fixtureRoot()
        let outcome = try Lint.Run.run(
            paths: [root],
            capturing: .all,
            configuration: Lint.Configuration { selected }
        )
        #expect(outcome.controls.failed.isEmpty)
        #expect(outcome.controls.unmeasured.isEmpty)
    }

    fileprivate static func rule(_ id: Swift.String) -> Lint.Rule.Configuration {
        .enable(
            .init(
                id: .init(id),
                default: .warning,
                controls: [
                    .init(
                        id: .init("\(id) fires"),
                        source: "public func twoWords() {}",
                        path: "Sources/Ordinary/Fixture.swift",
                        expectation: .findings(1)
                    )
                ],
                observe: Lint.Rule.measured { source, severity in
                    [
                        Diagnostic.Record(
                            location: Source.Location(
                                fileID: source.file.name.id,
                                filePath: source.file.name.path,
                                line: 1,
                                column: 1
                            ),
                            severity: severity,
                            identifier: id,
                            message: "fixture rule fired"
                        )
                    ]
                }
            )
        )
    }

    fileprivate static func read(
        key: Swift.String,
        applicability: Swift.String
    ) throws -> Lint.Profile {
        let path = try File.Path.Temporary.unique(
            prefix: "lint-profile-",
            key: key,
            suffix: ".json"
        )
        defer { File.Path.Temporary.remove(path) }
        try File(path).write.atomic(
            """
            {"schema":2,"revision":"revision","bundle":"gamma","applicability":\(applicability),"rules":["known"]}
            """
        )
        return try Lint.Profile.read(at: path)
    }

    fileprivate static func fixtureRoot(
        testFile: Swift.String = #filePath
    ) throws(Path::Path.Error) -> File.Path {
        var components = testFile.split(
            separator: "/",
            omittingEmptySubsequences: false
        ).map(Swift.String.init)
        _ = components.popLast()
        _ = components.popLast()
        components.append("Fixtures")
        components.append("path-filter-fixture")
        return try File.Path(components.joined(separator: "/"))
    }
}

extension `Lint.Profile Tests`.Test.`Edge Case` {
    @Test
    func `explicit profile refuses zero rules`() {
        #expect(throws: Lint.Profile.Error.self) {
            try Lint.Profile(bundle: "gamma", rules: [])
        }
    }

    @Test
    func `explicit profile refuses unknown rules`() throws {
        let profile = try Lint.Profile(
            bundle: "gamma",
            rules: [.init("unknown")]
        )

        #expect(throws: Lint.Profile.Error.self) {
            try profile.select(from: [])
        }
    }

    @Test
    func `explicit profile refuses a strict subset of its baked inventory`() throws {
        let known = `Lint.Profile Tests`.Test.Unit.rule("known")
        let other = `Lint.Profile Tests`.Test.Unit.rule("other")
        let profile = try Lint.Profile(
            bundle: "gamma",
            rules: [known.rule.id]
        )

        #expect(throws: Lint.Profile.Error.self) {
            try profile.select(from: [known, other])
        }
    }

    @Test
    func `schema two refuses a malformed target resolution`() {
        #expect(throws: Lint.Profile.Error.self) {
            try `Lint.Profile Tests`.Test.Unit.read(
                key: "malformed-target",
                applicability: """
                    [{"rule":"known","excludedTargets":[{"identity":"Declared Standard","sourceRoot":"Sources/Other/"}]}]
                    """
            )
        }
    }

    @Test
    func `schema two refuses a duplicate target identity`() {
        #expect(throws: Lint.Profile.Error.self) {
            try `Lint.Profile Tests`.Test.Unit.read(
                key: "duplicate-target",
                applicability: """
                    [{"rule":"known","excludedTargets":[{"identity":"Declared Standard","sourceRoot":"Sources/Declared Standard/"},{"identity":"Declared Standard","sourceRoot":"Sources/Declared Standard/"}]}]
                    """
            )
        }
    }
}

extension `Lint.Profile Tests`.Test.Unit {
    @Test
    func `a profile for another bundle than the requested one is rejected`() throws {
        let profile = try Lint.Profile(
            bundle: "alpha",
            rules: [Self.rule("known").rule.id]
        )
        do throws(Lint.Profile.Error) {
            _ = try profile.bound(to: "gamma")
            Issue.record("a alpha profile was accepted for the gamma bundle")
        } catch {
            #expect("\(error)".contains("profile bundle alpha does not match requested bundle gamma"))
        }
    }

    @Test
    func `a profile for the requested bundle is accepted`() throws {
        let profile = try Lint.Profile(
            bundle: "alpha",
            rules: [Self.rule("known").rule.id]
        )
        #expect(try profile.bound(to: "alpha").bundle == "alpha")
    }

    @Test
    func `an unrequested bundle keeps the profile's own bundle`() throws {
        let profile = try Lint.Profile(
            bundle: "beta",
            rules: [Self.rule("known").rule.id]
        )
        #expect(try profile.bound(to: nil).bundle == "beta")
    }
}

extension `Lint.Profile Tests`.Test.`Edge Case` {
    @Test
    func `applicability and its excluded targets are kept in a stable order`() throws {
        let zeta = try Lint.Profile.Target("Zeta", sourceRoot: "Sources/Zeta/")
        let alpha = try Lint.Profile.Target("Alpha", sourceRoot: "Sources/Alpha/")
        let applicability = try Lint.Profile.Applicability(rule: "zeta", excludedTargets: [zeta, alpha])
        #expect(applicability.excludedTargets == [alpha, zeta])

        let other = try Lint.Profile.Applicability(rule: "alpha", excludedTargets: [zeta])
        let profile = try Lint.Profile(
            bundle: "gamma",
            rules: ["zeta", "alpha"],
            applicability: [applicability, other]
        )
        #expect(profile.applicability.map(\.rule) == ["alpha", "zeta"])
    }
}

extension `Lint.Profile Tests`.Test.`Edge Case` {
    @Test
    func `a profile names each rule once, and excludes targets only for a rule it names, once`() throws {
        let target = try Lint.Profile.Target("Alpha", sourceRoot: "Sources/Alpha/")
        let known = try Lint.Profile.Applicability(rule: "known", excludedTargets: [target])
        let other = try Lint.Profile.Applicability(rule: "other", excludedTargets: [target])
        #expect(throws: Lint.Profile.Error.rules("duplicate rules")) {
            try Lint.Profile(bundle: "gamma", rules: ["known", "known"])
        }
        #expect(throws: Lint.Profile.Error.malformed("duplicate rule applicability")) {
            try Lint.Profile(bundle: "gamma", rules: ["known"], applicability: [known, known])
        }
        #expect(throws: Lint.Profile.Error.rules("applicability names a rule outside the profile")) {
            try Lint.Profile(bundle: "gamma", rules: ["known"], applicability: [other])
        }
        #expect(throws: Lint.Profile.Error.malformed("rule applicability has zero excluded targets")) {
            try Lint.Profile.Applicability(rule: "known", excludedTargets: [])
        }
    }

    @Test(arguments: ["", ".", "..", "A/B", #"A\B"#])
    func `a target is one folder name`(name: Swift.String) {
        #expect(throws: Lint.Profile.Error.malformed("invalid applicability target \(name)")) {
            try Lint.Profile.Target(name, sourceRoot: "Sources/\(name)/")
        }
    }

    @Test(arguments: ["Sources/Alpha", "Sources/AlphaX", "Tests/a/Alpha/", "Sources/Omega/", "Sources/Alpha//"])
    func `a target's source root is its folder under Sources`(root: Swift.String) {
        #expect(throws: Lint.Profile.Error.malformed("applicability target Alpha must resolve to Sources/Alpha/")) {
            try Lint.Profile.Target("Alpha", sourceRoot: root)
        }
    }

    @Test
    func `a bundle that holds one rule twice is refused`() throws {
        let known = `Lint.Profile Tests`.Test.Unit.rule("known")
        let profile = try Lint.Profile(bundle: "gamma", rules: ["known"])
        #expect(throws: Lint.Profile.Error.rules("duplicate baked rule known")) {
            try profile.select(from: [known, known])
        }
    }

    @Test
    func `a bundle with as many rules but another one is refused`() throws {
        let known = `Lint.Profile Tests`.Test.Unit.rule("known")
        let profile = try Lint.Profile(bundle: "gamma", rules: ["other"])
        #expect(throws: Lint.Profile.Error.rules("profile does not equal the complete baked bundle inventory")) {
            try profile.select(from: [known])
        }
    }

    @Test
    func `an excluded target adds controls only to a rule that has a firing one`() throws {
        let silent = Lint.Rule.Configuration.enable(
            Lint.Rule(
                id: "known",
                default: .warning,
                controls: [.init(id: "known is silent", source: "", path: "Fixture.swift", expectation: .clean)],
                observe: Lint.Rule.measured { _, _ in [] }
            )
        )
        let target = try Lint.Profile.Target("Alpha", sourceRoot: "Sources/Alpha/")
        let profile = try Lint.Profile(
            bundle: "gamma",
            rules: ["known"],
            applicability: [.init(rule: "known", excludedTargets: [target])]
        )
        #expect(try profile.select(from: [silent]).first?.rule.controls.map(\.id) == ["known is silent"])
    }

    @Test
    func `the controls of an excluded target stand in targets the profile does not exclude`() throws {
        let known = `Lint.Profile Tests`.Test.Unit.rule("known")
        let names = ["Alpha", "Alpha Convenience", "Ordinary Target"]
        let targets = try names.map { name throws(Lint.Profile.Error) in try Lint.Profile.Target(name, sourceRoot: "Sources/\(name)/") }
        let profile = try Lint.Profile(
            bundle: "gamma",
            rules: ["known"],
            applicability: [.init(rule: "known", excludedTargets: targets)]
        )
        let added = try #require(try profile.select(from: [known]).first).rule.controls.dropFirst()
        #expect(
            added.prefix(4).map(\.path.portable) == [
                "Sources/Alpha/Specification.swift",
                "Sources/Ordinary Target_/Vocabulary.swift",
                "Sources/Alpha Convenience_/Vocabulary.swift",
                "Sources/Ordinary Target_/Alpha.swift",
            ]
        )
        #expect(added.filter { $0.applicability == .applicable }.allSatisfy { $0.expectation == .findings(1) })
        #expect(added.filter { $0.applicability == .inapplicable }.map(\.expectation) == [.clean, .clean, .clean])
    }

    private static func read(contents: Swift.String) throws -> Lint.Profile {
        let path = try File.Path.Temporary.unique(prefix: "lint-profile-", key: "contents", suffix: ".json")
        defer { File.Path.Temporary.remove(path) }
        try File(path).write.atomic(contents)
        return try Lint.Profile.read(at: path)
    }

    @Test(arguments: [
        "[]",
        "{",
        #"{"schema":2,"bundle":"gamma","rules":["known"]}"#,
        #"{"schema":"2","bundle":"gamma","applicability":[],"rules":["known"]}"#,
        #"{"schema":2,"bundle":"gamma","applicability":["known"],"rules":["known"]}"#,
        #"{"schema":2,"bundle":"gamma","applicability":[{"rule":"known"}],"rules":["known"]}"#,
        #"{"schema":2,"bundle":"gamma","applicability":[{"rule":"known","excludedTargets":["Alpha"]}],"rules":["known"]}"#,
        #"{"schema":2,"bundle":"gamma","applicability":[{"rule":"known","excludedTargets":[{"identity":"Alpha"}]}],"rules":["known"]}"#,
    ])
    func `a profile file of another shape is malformed`(contents: Swift.String) throws {
        let error = try #require(throws: Lint.Profile.Error.self) { try Self.read(contents: contents) }
        guard case .malformed = error else {
            Issue.record("\(contents) gave \(error)")
            return
        }
    }

    @Test
    func `a profile file states schema two and names its bundle`() {
        #expect(throws: Lint.Profile.Error.schema(1)) {
            try Self.read(contents: #"{"schema":1,"bundle":"gamma","applicability":[],"rules":["known"]}"#)
        }
        #expect(throws: Lint.Profile.Error.bundle("")) {
            try Self.read(contents: #"{"schema":2,"bundle":"","applicability":[],"rules":["known"]}"#)
        }
    }

    @Test
    func `a profile file that is not there cannot be read`() throws {
        let path = try File.Path.Temporary.unique(prefix: "lint-profile-", key: "missing", suffix: ".json")
        let error = try #require(throws: Lint.Profile.Error.self) { try Lint.Profile.read(at: path) }
        guard case .read = error else {
            Issue.record("a missing file gave \(error)")
            return
        }
    }
}
