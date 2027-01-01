#if Check
    import Cardinal
    import File_System
    import Foundation
    import Git
    import Lint
    import Lint_Place
    import Lint_Check_Runner
    import Lint_Check
    import Standard_Library_Extensions_Test_Support
    import Testing

    extension Lint.Check.Engine.Driver {
        @Suite(.hang) struct Test {
            static func rule(_ controls: [Lint.Rule.Control]) -> Lint.Rule {
                Lint.Rule(
                    id: "no b",
                    default: .error,
                    controls: controls,
                    observe: Lint.Rule.measured { source, severity in
                        source.path.portable.hasSuffix("B.swift")
                            ? [.init(location: .init(fileID: "B", filePath: source.file.name.path, line: 1, column: 1), severity: severity, identifier: "no b", message: "b")]
                            : []
                    }
                )
            }

            static let fires = Lint.Rule.Control(id: "b fires", source: "enum B {}", path: "Sources/B.swift", expectation: .findings(1))

            static func measure(
                profile: Swift.String = #"{"schema":2,"bundle":"known","rules":["no b"],"applicability":[]}"#,
                files: [Swift.String: Swift.String] = ["A.swift": "enum A {}\n"],
                listed: [Git.Path] = ["A.swift"],
                generated: Swift.Set<Git.Path> = [],
                root: Swift.String? = nil,
                controls: [Lint.Rule.Control] = [fires]
            ) async throws -> Lint.Check.Measurement {
                let folder = FileManager.default.temporaryDirectory.appending(path: "source-linter-\(UUID().uuidString)")
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                defer { #expect(throws: Never.self) { try FileManager.default.removeItem(at: folder) } }
                try Data(profile.utf8).write(to: folder.appending(path: "profile.json"))
                for (path, text) in files { try Data(text.utf8).write(to: folder.appending(path: path)) }
                let driver = Lint.Check.Engine.Driver.linter(
                    bundles: { environment in environment["on"] == "1" ? ["known": [.enable(rule(controls))]] : [:] },
                    generated: { _ in generated }
                )
                let id = Lint.Check.Rule.ID(engine: driver.id, token: "no b")
                let engine = Lint.Check.Profile.Engine(
                    id: driver.id,
                    executable: "",
                    tool: .init(""),
                    environment: ["on": "1"],
                    artifactKinds: [.swift],
                    rules: [id],
                    configuration: .init(digest: .init(""), path: try File.Path(folder.appending(path: "profile.json").path))
                )
                let artifacts = listed.map {
                    Lint.Check.Artifact(path: $0, kind: .swift, purpose: .governedSource, provenance: .authored, digest: .init("00"))
                }
                return await driver.measure(.init(identity: "x", root: root ?? folder.path, artifacts: artifacts), engine)
            }

            static func reasons(_ measurement: Lint.Check.Measurement) -> [Lint.Check.Reason] {
                guard case .unmeasured(let reasons) = measurement.verdict else { return [] }
                return reasons
            }

            @Test func `the rules of the profile run on the listed files and on no other`() async throws {
                let files = ["A.swift": "enum A {}\n", "B.swift": "enum B {}\n"]
                let both = try await Self.measure(files: files, listed: ["A.swift", "B.swift"])
                guard case .findings(let findings) = both.verdict else {
                    Issue.record("expected one finding, got \(both.verdict)")
                    return
                }
                #expect(findings.map(\.rule.token) == ["no b"])
                #expect(both.files.count == 2)
                let one = try await Self.measure(files: files, listed: ["A.swift", "B.swift"], generated: ["B.swift"])
                guard case .clean = one.verdict else {
                    Issue.record("a generated file was linted: \(one.verdict)")
                    return
                }
                #expect(one.files.count == 1)
            }

            @Test(arguments: [
                ("no profile", "in-process-linter-error", "malformed"),
                (#"{"schema":2,"bundle":"known","rules":["other"],"applicability":[]}"#, "in-process-linter-error", "rules"),
                (#"{"schema":2,"bundle":"unknown","rules":["no b"],"applicability":[]}"#, "unknown-bundle", "runner does not bake bundle 'unknown'"),
            ])
            func `a profile that does not fit is unmeasured, never clean`(_ profile: Swift.String, _ code: Swift.String, _ detail: Swift.String) async throws {
                let measured = try await Self.measure(profile: profile)
                #expect(Self.reasons(measured).map(\.code) == [code])
                #expect(Self.reasons(measured).first?.detail.contains(detail) == true)
                #expect(measured.files == ["A.swift"])
            }

            @Test func `a subject that cannot be read is unmeasured, never clean`() async throws {
                #expect(try await Self.reasons(Self.measure(root: "")).map(\.code) == ["in-process-linter-error"])
                #expect(try await Self.reasons(Self.measure(files: [:])).map(\.code) == ["file-mismatch"])
            }

            @Test func `a rule without a control stops the measurement with the linter's own error`() async throws {
                let measured = try await Self.measure(controls: [])
                #expect(Self.reasons(measured).map(\.code) == ["in-process-linter-error"])
                #expect(Self.reasons(measured).first?.detail.contains("invalidControlCatalog") == true)
            }

            @Test func `the linter in this process proposes no repair of its own`() async {
                let driver = Lint.Check.Engine.Driver.linter(bundles: { _ in [:] }, generated: { _ in [] })
                let engine = Lint.Check.Profile.Engine(
                    id: driver.id,
                    executable: "",
                    tool: .init(""),
                    artifactKinds: [],
                    rules: [],
                    configuration: .init(digest: .init(""), path: "/profile.json")
                )
                let proposal = await driver.repair(.init(identity: "x", root: "/", artifacts: []), engine)
                #expect(proposal.edits.isEmpty)
                #expect(proposal.refusals == [.init(code: "unsupported", detail: "linter proposal unavailable")])
            }
        }
    }
#endif
