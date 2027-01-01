#if Check
    import Git
    import Lint_Check
    import Lint_Check_Swift_Format
    import Testing

    enum `Lint Check Swift Format Tests` {}

    extension `Lint Check Swift Format Tests` {
        @Suite struct Format {}

        static let engine = Lint.Check.Engine.ID("swift-format")
        static let rules = [Lint.Check.Rule.ID(engine: engine, token: "format")]

        static func subject(root: Swift::String = "/w/p", files: [Swift::String] = ["Sources/A.swift", "Sources/B.swift"]) throws -> Lint.Check.Subject {
            .init(
                identity: "p",
                root: root,
                artifacts: try files.map { file in
                    .init(
                        path: try #require(.init(rawValue: file)),
                        kind: file.hasSuffix(".swift") ? .swift : .configuration,
                        purpose: .governedSource,
                        provenance: .authored,
                        digest: .init("digest of \(file)")
                    )
                }
            )
        }

        static func measurement(
            of subject: Lint.Check.Subject,
            rules: [Lint.Check.Rule.ID] = rules,
            status: Swift::Int32 = 1,
            output: Swift::String = "",
            _ lines: [Swift::String] = []
        ) -> Lint.Check.Measurement {
            .format(engine: engine, subject: subject, rules: rules, status: status, output: output, diagnostics: lines.joined(separator: "\n"))
        }

        static func reasons(_ measurement: Lint.Check.Measurement) -> [Lint.Check.Reason] {
            if case .unmeasured(let reasons) = measurement.verdict { reasons } else { [] }
        }

        static func findings(_ measurement: Lint.Check.Measurement) -> [Lint.Check.Finding] {
            if case .findings(let findings) = measurement.verdict { findings } else { [] }
        }
    }

    extension `Lint Check Swift Format Tests`.Format {
        typealias Support = `Lint Check Swift Format Tests`

        @Test
        func `a finding holds the place, the rule and the text the formatter printed, and every file is measured`() throws {
            let measurement = Support.measurement(of: try Support.subject(), ["/w/p/Sources/B.swift:12:7: error: [Spacing] remove 1 space"])
            let finding = try #require(Support.findings(measurement).first)
            #expect(Support.findings(measurement).count == 1)
            #expect(finding.rule == Support.rules[0])
            #expect(finding.diagnostic.location.file.id == "/w/p/Sources/B.swift")
            #expect(finding.diagnostic.location.file.path == "/w/p/Sources/B.swift")
            #expect(finding.diagnostic.location.line == 12)
            #expect("\(finding.diagnostic.location.column)" == "7")
            #expect(finding.diagnostic.severity == .error)
            #expect(finding.diagnostic.identifier == "Spacing")
            #expect(finding.diagnostic.message == "remove 1 space")
            #expect(measurement.files == ["/w/p/Sources/A.swift", "/w/p/Sources/B.swift"])
            #expect(measurement.observations.map(\.file) == measurement.files)
            #expect(measurement.observations.allSatisfy { $0.applicable && $0.coverage == .measured && $0.rule == Support.rules[0] })
            #expect(measurement.repairs.map(\.file) == ["/w/p/Sources/B.swift"])
        }

        @Test
        func `a finding on the first line and column is read, and a line or column of zero is malformed`() throws {
            let subject = try Support.subject()
            #expect(Support.findings(Support.measurement(of: subject, ["/w/p/Sources/A.swift:1:1: error: [Spacing] x"])).count == 1)
            for place in ["0:1", "1:0", "x:1", "1:x"] {
                let line = "/w/p/Sources/A.swift:\(place): error: [Spacing] x"
                #expect(Support.reasons(Support.measurement(of: subject, [line])) == [.init(code: "malformed-output", detail: line)])
            }
        }

        @Test
        func `a root that ends with a slash gives the same files`() throws {
            let measurement = Support.measurement(of: try Support.subject(root: "/w/p/"), ["/w/p/Sources/A.swift:1:1: error: [Spacing] x"])
            #expect(measurement.files == ["/w/p/Sources/A.swift", "/w/p/Sources/B.swift"])
            #expect(Support.findings(measurement).count == 1)
        }

        @Test
        func `a root with a colon of its own is part of the file's name`() throws {
            let findings = Support.findings(Support.measurement(of: try Support.subject(root: "C:/w:1/p"), ["C:/w:1/p/Sources/A.swift:2:3: error: [Spacing] x"]))
            #expect(findings.map(\.diagnostic.location.file.id) == ["C:/w:1/p/Sources/A.swift"])
            #expect(findings.map(\.diagnostic.location.line) == [2])
        }

        @Test
        func `a subject without Swift files is unmeasured, and only its Swift files are measured`() throws {
            let none = Support.measurement(of: try Support.subject(files: ["Package.resolved"]), status: 0)
            #expect(Support.reasons(none) == [.init(code: "zero-files", detail: "no files")])
            let some = Support.measurement(of: try Support.subject(files: ["Package.resolved", "Sources/A.swift"]), status: 0)
            #expect(some.files == ["/w/p/Sources/A.swift"])
        }

        @Test(arguments: [
            [],
            [Lint.Check.Rule.ID(engine: .init("swiftlint"), token: "format")],
            [Lint.Check.Rule.ID(engine: `Lint Check Swift Format Tests`.engine, token: "other")],
            `Lint Check Swift Format Tests`.rules + `Lint Check Swift Format Tests`.rules,
        ])
        func `a profile that is not the one format rule is unmeasured`(rules: [Lint.Check.Rule.ID]) throws {
            let measurement = Support.measurement(of: try Support.subject(), rules: rules, status: 0)
            #expect(Support.reasons(measurement).map(\.code) == ["rule-profile"])
            #expect(measurement.rules.active == rules)
            #expect(measurement.rules.applicable.isEmpty)
            #expect(measurement.files == ["Sources/A.swift", "Sources/B.swift"])
        }

        @Test
        func `text on standard output is unmeasured`() throws {
            let measurement = Support.measurement(of: try Support.subject(), status: 0, output: "let a = 1")
            #expect(Support.reasons(measurement) == [.init(code: "unexpected-output", detail: "swift-format wrote stdout")])
        }

        @Test(arguments: [Swift::Int32(-1), 2, 139])
        func `a status the formatter does not define is unmeasured and named`(status: Swift::Int32) throws {
            let measurement = Support.measurement(of: try Support.subject(), status: status)
            #expect(Support.reasons(measurement) == [.init(code: "engine-status", detail: "status \(status)")])
        }

        @Test
        func `a status that disagrees with the findings is unmeasured`() throws {
            let subject = try Support.subject()
            let silent = Support.measurement(of: subject, status: 1)
            let clean = Support.measurement(of: subject, status: 0, ["/w/p/Sources/A.swift:1:1: error: [Spacing] x"])
            for measurement in [silent, clean] {
                #expect(Support.reasons(measurement) == [.init(code: "engine-status-mismatch", detail: "status and findings disagree")])
            }
        }

        @Test(arguments: [
            "/w/p/Sources/C.swift:1:1: error: [Spacing] a file outside the subject",
            "/w/p/Sources/A.swift:1:1: warning: [Spacing] a severity strict mode does not give",
            "/w/p/Sources/A.swift:1:1: error: no rule",
            "/w/p/Sources/A.swift:1:1: error: [Spacing a rule that never closes",
            "a line: of text",
        ])
        func `a line that is no finding of the subject makes the run unmeasured`(line: Swift::String) throws {
            #expect(Support.reasons(Support.measurement(of: try Support.subject(), [line])) == [.init(code: "malformed-output", detail: line)])
        }

        @Test
        func `a file whose name no path can hold makes the run unmeasured`() throws {
            let line = "/w\u{0}/Sources/A.swift:1:1: error: [Spacing] x"
            #expect(Support.reasons(Support.measurement(of: try Support.subject(root: "/w\u{0}"), [line])) == [.init(code: "malformed-output", detail: line)])
        }

        @Test
        func `notes and warnings without a rule are context`() throws {
            let measurement = Support.measurement(
                of: try Support.subject(),
                status: 0,
                ["/w/p/Sources/A.swift:1:1: note: declared here", "/w/p/Sources/A.swift:1:1:\twarning: careful"]
            )
            guard case .clean = measurement.verdict else {
                Issue.record("expected a clean verdict, got \(measurement.verdict)")
                return
            }
        }

        @Test
        func `a quoted text over several lines is one message, up to its closing quote or the next finding`() throws {
            let subject = try Support.subject()
            let head = "/w/p/Sources/A.swift:3:4: error: [NeverForceUnwrap] do not force unwrap 'Example("
            let next = "/w/p/Sources/B.swift:1:1: error: [Spacing] x"
            let closed = Support.findings(Support.measurement(of: subject, [head, "  a: 1", ")'", next]))
            #expect(closed.map(\.diagnostic.message) == ["do not force unwrap 'Example(\n  a: 1\n)'", "x"])
            let apostrophe = Support.findings(Support.measurement(of: subject, [head, next]))
            #expect(apostrophe.map(\.diagnostic.message) == ["do not force unwrap 'Example(", "x"])
            let open = Support.measurement(of: subject, [head, "  a: 1"])
            #expect(Support.reasons(open) == [.init(code: "malformed-output", detail: head + "\n  a: 1")])
        }

        @Test
        func `apostrophes inside a quoted text do not end the message`() throws {
            let head = "/w/p/Sources/A.swift:3:4: error: [NeverForceUnwrap] do not force unwrap 'self.read("
            let quoted = ["    // 'count' is in range", "    // and can't overflow", "    at: index", ")'"]
            let next = "/w/p/Sources/B.swift:1:1: error: [Spacing] x"
            let findings = Support.findings(Support.measurement(of: try Support.subject(), [head] + quoted + [next]))
            #expect(findings.map(\.diagnostic.message) == [(["do not force unwrap 'self.read("] + quoted).joined(separator: "\n"), "x"])
        }

        @Test
        func `a line after a finding that belongs to no quote is malformed`() throws {
            let measurement = Support.measurement(of: try Support.subject(), ["/w/p/Sources/A.swift:1:1: error: [Spacing] x", "stray", "more"])
            #expect(Support.reasons(measurement) == [.init(code: "malformed-output", detail: "stray")])
        }

        @Test
        func `a message with colons keeps them, and a repeated finding counts once`() throws {
            let line = "/w/p/Sources/A.swift:3:4: error: [Spacing] write 'a: b', not 'a : b'"
            let findings = Support.findings(Support.measurement(of: try Support.subject(), [line, line]))
            #expect(findings.map(\.diagnostic.message) == ["write 'a: b', not 'a : b'"])
        }
    }
#endif
