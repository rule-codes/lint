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
