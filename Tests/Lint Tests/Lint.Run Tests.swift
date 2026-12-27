import Byte
import File_System
import Lint_Place
import Testing

@testable import Lint

enum `Lint.Run Tests` {}

extension `Lint.Run Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Run Tests`.Test {
    @Suite struct `Brand Pre-Pass` {}
}

extension Lint.Rule {
    fileprivate static let `brand aware fixture` = Lint.Rule(
        id: "brand aware fixture",
        default: .warning,
        controls: [
            .init(
                id: "brand aware fixture fires without the brand",
                source: "let value = 0",
                path: "Fixture.swift",
                expectation: .findings(1)
            )
        ],
        observe: Lint.Rule.measured { source, severity in
            if Lint.Brand.owned(["Cardinal"], in: source) { return [] }
            return [
                Diagnostic.Record(
                    location: Source.Location(
                        fileID: source.file.name.id,
                        filePath: source.file.name.path,
                        line: 1,
                        column: 1
                    ),
                    severity: severity,
                    identifier: "brand aware fixture",
                    message: "brand aware fixture rule fired"
                )
            ]
        }
    )
}

extension `Lint.Run Tests`.Test.`Brand Pre-Pass` {
    private static func fixtureRoot(
        _ name: Swift.String,
        testFile: Swift.String = #filePath
    ) throws(Path::Path.Error) -> File.Path {
        var components: [Swift.String] =
            testFile
            .split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" })
            .map(Swift.String.init)
        _ = components.popLast()
        _ = components.popLast()
        components.append("Fixtures")
        components.append(name)
        return try File.Path(components.joined(separator: "/"))
    }

    @Test
    func `brand owner run self-suppresses across files`() throws(Lint.Run.Error) {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot("brand-prepass-fixture")
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`brand aware fixture`)
        }
        let findings = try Lint.Run.run(paths: [root], configuration: configuration)
        #expect(findings.count == 0)
    }

    @Test
    func `brand owner run on its one file self-suppresses`() throws {
        let root = try Self.fixtureRoot("brand-prepass-fixture").appending(File.Path("Sources/Owner/Cardinal.swift"))
        let configuration = Lint.Configuration {
            .enable(.`brand aware fixture`)
        }
        #expect(try Lint.Run.run(paths: [root], configuration: configuration).count == 0)
    }

    @Test
    func `consumer run without the brand still fires`() throws(Lint.Run.Error) {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot("brand-consumer-fixture")
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`brand aware fixture`)
        }
        let findings = try Lint.Run.run(paths: [root], configuration: configuration)
        #expect(findings.count == 1)
    }
}

extension Lint.Rule {
    fileprivate static let `test fixture` = Lint.Rule(
        id: "test fixture",
        default: .warning,
        controls: [
            .init(
                id: "test fixture run fires",
                source: "let value = 0",
                path: "Fixture.swift",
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
                    identifier: "test fixture",
                    message: "fixture rule fired"
                )
            ]
        }
    )
}

extension Lint.Rule {
    fileprivate static let `beside fixture` = Lint.Rule(
        id: "beside fixture",
        default: .warning,
        controls: [
            .init(
                id: "beside fixture passes elsewhere",
                source: "let value = 0",
                path: "Fixture.swift",
                expectation: .clean
            )
        ],
        observe: Lint.Rule.measured { source, severity in
            let here = source.file.name.id.replacing("\\", with: "/")
            guard here.hasSuffix("/Sources/A/x.swift") else { return [] }
            let beside: File.Path
            do throws(File.Path.Error) {
                beside = try File.Path(here.replacing("/Sources/A/x.swift", with: "/Sources/B/y.swift"))
            } catch {
                Issue.record("fixture path unavailable: \(error)")
                return []
            }
            return [
                Diagnostic.Record(
                    location: Source.Location(fileID: beside.string, filePath: beside, line: 1, column: 1),
                    severity: severity,
                    identifier: "beside fixture",
                    message: "a file beside this one breaks the rule"
                )
            ]
        }
    )
}

extension `Lint.Run Tests`.Test.Integration {

    private static func fixtureRoot(
        testFile: Swift.String = #filePath
    ) throws(Path::Path.Error) -> File.Path {

        var components: [Swift.String] =
            testFile
            .split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" })
            .map(Swift.String.init)
        _ = components.popLast()
        _ = components.popLast()
        components.append("Fixtures")
        components.append("path-filter-fixture")
        return try File.Path(components.joined(separator: "/"))
    }

    @Test
    func `paths .all yields findings for both A and B`() throws(Lint.Run.Error) {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot()
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`test fixture`, paths: .all)
        }
        let findings = try Lint.Run.run(paths: [root], configuration: configuration)
        #expect(findings.count == 2)
    }

    @Test
    func `a file the run does not include is neither linted nor counted`() throws(Lint.Run.Error) {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot()
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`test fixture`, paths: .all)
        }
        let outcome = try Lint.Run.run(
            paths: [root],
            capturing: .all,
            configuration: configuration,
            including: { !$0.portable.hasPrefix("Sources/B/") }
        )
        #expect(outcome.findings.count == 1)
        #expect(outcome.files.count == 1)
        #expect(outcome.files.first?.description.replacing("\\", with: "/").hasSuffix("/Sources/A/x.swift") == true)
    }

    @Test
    func `a finding placed in a file the run does not include is not reported`() throws {
        let root = try Self.fixtureRoot()
        let configuration = Lint.Configuration { .enable(.`beside fixture`) }
        let whole = try Lint.Run.run(paths: [root], capturing: .all, configuration: configuration)
        #expect(whole.findings.count == 1)
        #expect(whole.repairs.map(\.file) == whole.findings.compactMap(\.record.location.file.path))
        let narrowed = try Lint.Run.run(
            paths: [root],
            capturing: .all,
            configuration: configuration,
            including: { !$0.portable.hasPrefix("Sources/B/") }
        )
        #expect(narrowed.files.count == 1)
        #expect(narrowed.findings.isEmpty)
        #expect(narrowed.repairs.isEmpty)
    }

    @Test
    func `paths .including A yields finding for A only`() throws(Lint.Run.Error) {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot()
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`test fixture`, paths: .including(["Sources/A"]))
        }
        let findings = try Lint.Run.run(paths: [root], configuration: configuration)
        #expect(findings.count == 1)
        #expect(findings.first?.record.location.file.path?.string.replacing("\\", with: "/").hasSuffix("/Sources/A/x.swift") == true)
    }

    @Test
    func `paths .excluding B yields finding for A only`() throws(Lint.Run.Error) {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot()
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`test fixture`, paths: .excluding(["Sources/B"]))
        }
        let findings = try Lint.Run.run(paths: [root], configuration: configuration)
        #expect(findings.count == 1)
        #expect(findings.first?.record.location.file.path?.string.replacing("\\", with: "/").hasSuffix("/Sources/A/x.swift") == true)
    }

    @Test
    func `paths .including non-matching yields no findings`() throws(Lint.Run.Error) {

        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot()
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`test fixture`, paths: .including(["Tests/Fixtures/Other"]))
        }
        let findings = try Lint.Run.run(paths: [root], configuration: configuration)
        #expect(findings.count == 0)
    }
}

extension `Lint.Run Tests`.Test.Unit {
    private static func licenseRoot(key: Swift.String) -> File.Path? {
        let root: File.Path
        do throws(File.Path.Error) {
            root = try File.Path.Temporary.unique(prefix: "lint-license-root-", key: key, suffix: "")
        } catch {
            Issue.record("temporary license root unavailable: \(error)")
            return nil
        }
        do throws(File.System.Create.Directory.Error) {
            try File.Directory(root).create.recursive()
        } catch {
            Issue.record("license root creation failed: \(error)")
            return nil
        }
        return root
    }

    @Test
    func `the package license is read from LICENSE.md, then LICENSE`() throws(File.System.Write.Atomic.Error) {
        guard let markdown = Self.licenseRoot(key: "markdown") else { return }
        defer { File.Path.Temporary.remove(markdown) }
        try File(markdown / "LICENSE.md").write.atomic("Apache License")
        #expect(Lint.Run.license(at: markdown) == .text("Apache License"))
        guard let plain = Self.licenseRoot(key: "plain") else { return }
        defer { File.Path.Temporary.remove(plain) }
        try File(plain / "LICENSE").write.atomic("MIT License")
        #expect(Lint.Run.license(at: plain) == .text("MIT License"))
    }

    @Test
    func `a package without a license file reads as absent`() {
        guard let root = Self.licenseRoot(key: "absent") else { return }
        defer { File.Path.Temporary.remove(root) }
        #expect(Lint.Run.license(at: root) == .absent)
    }
}

extension `Lint.Run Tests`.Test.`Brand Pre-Pass` {
    @Test
    func `a generated file is not linted`() throws(Lint.Run.Error) {
        let root: File.Path
        do throws(Path::Path.Error) {
            root = try Self.fixtureRoot("generated-file-fixture")
        } catch {
            Issue.record("fixture root unavailable: \(error)")
            return
        }
        let configuration = Lint.Configuration {
            .enable(.`test fixture`)
        }
        let outcome = try Lint.Run.run(paths: [root], capturing: .all, configuration: configuration)
        #expect(outcome.findings.count == 1)
        #expect(outcome.files.count == 1)
    }
}

extension `Lint.Run Tests`.Test.`Edge Case` {
    private static func rule(controls: [Lint.Rule.Control]) -> Lint.Rule {
        Lint.Rule(id: "fixture", default: .warning, controls: controls, observe: Lint.Rule.measured { _, _ in [] })
    }

    private static func control(_ id: Lint.Rule.Control.ID, _ expectation: Lint.Rule.Control.Expectation = .clean) -> Lint.Rule.Control {
        .init(id: id, source: "", path: "Fixture.swift", expectation: expectation)
    }

    @Test(
        arguments: [
            ([], "rule 'fixture' has zero controls"),
            ([control("")], "duplicate or empty control identity"),
            ([control("one"), control("one")], "duplicate or empty control identity"),
            ([control("one", .findings(0))], "control 'one' has invalid count"),
        ] as [([Lint.Rule.Control], Swift.String)]
    )
    func `a run refuses a rule whose controls prove nothing`(controls: [Lint.Rule.Control], reason: Swift.String) {
        #expect(throws: Lint.Run.Error.invalidControlCatalog(reason)) {
            try Lint.Run.run(paths: [], configuration: Lint.Configuration { .enable(Self.rule(controls: controls)) })
        }
    }

    @Test
    func `a control that applies where none was expected is unmeasured`() throws {
        let control = Lint.Rule.Control(id: "one", source: "", path: "Fixture.swift", expectation: .clean, applicability: .inapplicable)
        let outcome = try Lint.Run.run(
            paths: [],
            capturing: .all,
            configuration: Lint.Configuration { .enable(Self.rule(controls: [control])) }
        )
        #expect(outcome.controls.map(\.coverage) == [.unmeasured(.other(code: "control-applicability-mismatch", detail: "one"))])
    }

    private static func folder(_ files: [Swift.String: [Byte]]) throws -> File.Path {
        let root = try File.Path.Temporary.unique(prefix: "lint-run-", key: "folder", suffix: "")
        try File.Directory(root).create.recursive()
        for (name, bytes) in files { try File(root / (try File.Path(name))).write.atomic(bytes.span) }
        return root
    }

    @Test
    func `a source that is not there, or is not UTF-8, stops the run`() throws {
        let root = try Self.folder(["broken.swift": [0x6C, 0xFF].map(Byte.init(bitPattern:))])
        defer { File.Path.Temporary.remove(root) }
        let missing = root / "missing.swift"
        #expect(throws: Lint.Run.Error.fileNotReadable(path: missing)) {
            try Lint.Run.run(paths: [missing], configuration: .empty)
        }
        #expect(throws: Lint.Run.Error.nonUTF8(path: root / "broken.swift")) {
            try Lint.Run.run(paths: [root], configuration: .empty)
        }
    }

    private static func unsearched(_ root: File.Path) -> Lint.Run.Error? {
        do throws(Lint.Run.Error) {
            _ = try Lint.Run.run(paths: [root], configuration: .empty)
            return nil
        } catch {
            return error
        }
    }

    @Test
    func `a root that is not there, or is no folder, stops the run and is named`() throws {
        let folder = try Self.folder(["notes.txt": []])
        defer { File.Path.Temporary.remove(folder) }
        for root in [folder / "missing", folder / "notes.txt"] {
            guard case .folderNotSearchable(let path, _) = Self.unsearched(root) else {
                Issue.record("the run over \(root) did not fail on its search")
                continue
            }
            #expect(path == root)
        }
    }

    @Test
    func `a folder without Swift files gives an outcome without files`() throws {
        let empty = try Self.folder([:])
        defer { File.Path.Temporary.remove(empty) }
        let other = try Self.folder(["notes.txt": []])
        defer { File.Path.Temporary.remove(other) }
        let outcome = try Lint.Run.run(paths: [empty, other], capturing: .all, configuration: .empty)
        #expect(outcome.files.isEmpty)
        #expect(outcome.findings.isEmpty)
    }

    private static func placed(path: @escaping @Sendable (File.Path?) -> File.Path?, line: Text.Line.Number) -> Lint.Rule {
        Lint.Rule(
            id: "placed",
            default: .warning,
            suppression: .both,
            controls: [control("placed fires", .findings(1))],
            observe: Lint.Rule.measured { source, severity in
                [
                    Diagnostic.Record(
                        location: Source.Location(fileID: source.file.name.id, filePath: path(source.file.name.path), line: line, column: 1),
                        severity: severity,
                        identifier: "placed",
                        message: "fixture finding"
                    )
                ]
            }
        )
    }

    @Test
    func `a finding without a path belongs to the file the rule read`() throws {
        let root = try Self.folder(["x.swift": [Byte](utf8: "let a = 1")])
        defer { File.Path.Temporary.remove(root) }
        let outcome = try Lint.Run.run(
            paths: [root],
            capturing: .all,
            configuration: Lint.Configuration { .enable(Self.placed(path: { _ in nil }, line: 1)) }
        )
        #expect(outcome.findings.count == 1)
        #expect(outcome.repairs.map(\.file) == [root / "x.swift"])
    }

    @Test(arguments: [0, 1, 2, 3, 4] as [Text.Line.Number])
    func `a finding has the visibility of the declaration on its line, and is internal outside the code`(line: Text.Line.Number) throws {
        let root = try Self.folder(["x.swift": [Byte](utf8: "\npublic func a() {}\n")])
        defer { File.Path.Temporary.remove(root) }
        let findings = try Lint.Run.run(
            paths: [root],
            configuration: Lint.Configuration { .enable(Self.placed(path: { $0 }, line: line)) }
        )
        #expect(findings.map(\.visibility) == [line == 2 ? .public : .internal])
    }

    @Test
    func `a run keeps the findings, the suppressed ones, or both`() throws {
        let root = try Self.folder([
            "kept.swift": [Byte](utf8: "let a = 1"),
            "suppressed.swift": [Byte](utf8: "let a = 1 // swift-linter:disable:line placed"),
        ])
        defer { File.Path.Temporary.remove(root) }
        let counts = try Lint.Run.Capture.allCases.map { capture throws(Lint.Run.Error) in
            let outcome = try Lint.Run.run(
                paths: [root],
                capturing: capture,
                configuration: Lint.Configuration { .enable(Self.placed(path: { $0 }, line: 1)) }
            )
            return [outcome.findings.count, outcome.suppressed.count]
        }
        #expect(counts == [[1, 0], [0, 1], [1, 1]])
    }
}

extension `Lint.Run Tests`.Test.`Edge Case` {
    @Test
    func `every file of a run is read with the facts of all its roots`() throws {
        let one = try Self.folder([
            "LICENSE.md": [Byte](utf8: "first"), "README.md": [Byte](utf8: "x"), "a.swift": [Byte](utf8: "import Alpha\nstruct A {}"),
        ])
        defer { File.Path.Temporary.remove(one) }
        let two = try Self.folder([
            "LICENSE.md": [Byte](utf8: "second"), "NOTES.md": [Byte](utf8: "x"), "b.swift": [Byte](utf8: "import Beta\nstruct B {}"),
        ])
        defer { File.Path.Temporary.remove(two) }
        try File.Directory(two / "inner").create.recursive()
        try File(two / "inner" / "Package.swift").write.atomic("import PackageDescription")
        let rule = Lint.Rule(
            id: "facts",
            default: .warning,
            controls: [Self.control("facts pass")],
            observe: { source, _ in
                guard source.path != "Fixture.swift" else { return .init(findings: [], coverage: .measured) }
                let known =
                    source.index.license == .text("first") && source.index.documents == ["LICENSE.md", "README.md", "NOTES.md"]
                    && source.index.packages == ["inner"] && source.types == ["A", "B"]
                    && source.index.imports.values.flatMap { $0.map(\.module) }.sorted() == ["Alpha", "Beta"]
                return .init(findings: [], coverage: known ? .measured : .unmeasured(.missingSemanticContext))
            }
        )
        let outcome = try Lint.Run.run(paths: [one, two], capturing: .all, configuration: Lint.Configuration { .enable(rule) })
        #expect(outcome.files == [one / "a.swift", two / "b.swift"])
        #expect(outcome.observations.map(\.coverage) == [.measured, .measured])
    }
}

extension `Lint.Run Tests`.Test.`Edge Case` {
    @Test
    func `a finding placed in a generated file is not reported`() throws {
        let root = try Self.folder([
            "generated.swift": [Byte](utf8: "// swift-format-ignore-file\nlet a = 1"), "x.swift": [Byte](utf8: "let b = 1"),
        ])
        defer { File.Path.Temporary.remove(root) }
        func findings(in name: File.Path) throws(Lint.Run.Error) -> Swift.Int {
            let target = root.appending(name)
            let rule = Self.placed(path: { _ in target }, line: 1)
            return try Lint.Run.run(paths: [root], configuration: Lint.Configuration { .enable(rule) }).count
        }
        #expect(try findings(in: "x.swift") == 1)
        #expect(try findings(in: "generated.swift") == 0)
    }
}
