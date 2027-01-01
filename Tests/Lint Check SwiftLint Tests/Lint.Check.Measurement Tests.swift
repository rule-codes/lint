#if Check
    import Git
    import Lint_Check
    import Lint_Check_SwiftLint
    import Testing

    @Suite struct `Lint.Check.Measurement Tests` {
        typealias Measurement = Lint.Check.Measurement

        static let engine = Lint.Check.Engine.ID("swiftlint")
        static let rules = [rule("colon"), rule("line_length")]

        static func rule(_ token: Swift.String, of engine: Lint.Check.Engine.ID = Self.engine) -> Lint.Check.Rule.ID {
            .init(engine: engine, token: token)
        }

        static func subject(root: Swift.String = "/repo", _ paths: [Git.Path] = ["B.swift", "A.swift"]) -> Lint.Check.Subject {
            .init(
                identity: "rule-codes/example",
                root: root,
                artifacts: paths.map { .init(path: $0, kind: .swift, purpose: .governedSource, provenance: .authored, digest: .init("00")) }
            )
        }

        static func record(
            file: Swift.String = #""/repo/A.swift""#,
            line: Swift.String = "3",
            character: Swift.String = "7",
            rule: Swift.String = #""colon""#,
            severity: Swift.String = #""Warning""#,
            reason: Swift.String = #""spaces""#,
            type: Swift.String = #""Colon""#
        ) -> Swift.String {
            #"{"character":\#(character),"file":\#(file),"line":\#(line),"reason":\#(reason),"rule_id":\#(rule),"severity":\#(severity),"type":\#(type)}"#
        }

        static func lint(
            _ records: [Swift.String],
            of subject: Lint.Check.Subject = Self.subject(),
            rules: [Lint.Check.Rule.ID] = Self.rules,
            status: Swift.Int32 = 0,
            diagnostics: Swift.String = ""
        ) -> Measurement {
            .lint(
                engine: engine,
                subject: subject,
                rules: rules,
                status: status,
                output: "[" + records.joined(separator: ",") + "]",
                diagnostics: diagnostics
            )
        }

        static func reasons(_ measurement: Measurement) -> [Lint.Check.Reason]? {
            guard case .unmeasured(let reasons) = measurement.verdict else { return nil }
            return reasons
        }

        @Test func `a finding holds the place, rule, severity and text that swiftlint gave, and has no repair`() {
            let measurement = Self.lint([Self.record()])
            guard case .findings(let findings) = measurement.verdict else {
                Issue.record("expected findings, got \(measurement.verdict)")
                return
            }
            #expect(
                findings == [
                    .init(
                        rule: Self.rule("colon"),
                        diagnostic: .init(
                            location: .init(fileID: "/repo/A.swift", filePath: "/repo/A.swift", line: 3, column: 7),
                            severity: .warning,
                            identifier: "colon",
                            message: "spaces"
                        ),
                        repair: .unavailable(.init(code: "repair-evidence-unavailable", detail: "/repo/A.swift"))
                    )
                ]
            )
            #expect(measurement.repairs.map(\.file) == ["/repo/A.swift"])
        }

        @Test func `a clean run has measured every rule in every file`() {
            let measurement = Self.lint([])
            guard case .clean = measurement.verdict else {
                Issue.record("expected a clean measurement, got \(measurement.verdict)")
                return
            }
            #expect(measurement.files == ["/repo/A.swift", "/repo/B.swift"])
            #expect(measurement.rules.active == Self.rules)
            #expect(measurement.rules.applicable == Self.rules)
            #expect(
                measurement.observations
                    == ["/repo/A.swift", "/repo/B.swift"].flatMap { file in
                        Self.rules.map { .init(file: file, rule: $0, applicable: true, coverage: .measured) }
                    }
            )
        }

        @Test func `findings are in the order of file, line, column and rule, and a finding without a column stands at the first`() {
            let ordered = [
                Self.record(line: "1", character: "null"), Self.record(line: "1", character: "2"), Self.record(line: "1", character: "2", rule: #""line_length""#),
                Self.record(line: "2", character: "1"), Self.record(file: #""/repo/B.swift""#, line: "1", character: "1", severity: #""Error""#),
            ]
            guard case .findings(let findings) = Self.lint(ordered.reversed(), status: 2).verdict else {
                Issue.record("expected findings")
                return
            }
            #expect(
                findings.map { "\($0.diagnostic.location) \($0.rule.token)" } == [
                    "/repo/A.swift:1:1 colon", "/repo/A.swift:1:2 colon", "/repo/A.swift:1:2 line_length", "/repo/A.swift:2:1 colon", "/repo/B.swift:1:1 colon",
                ]
            )
            #expect(findings.map { $0.diagnostic.severity == .error } == [false, false, false, false, true])
        }

        @Test(arguments: [
            (record(line: "0"), "finding-location", "line must be positive"),
            (record(line: "-1"), "finding-location", "line must be positive"),
            (record(character: "0"), "finding-location", "character must be positive or null"),
            (record(character: "-9223372036854775808"), "finding-location", "character must be positive or null"),
            (record(line: #""3""#), "malformed-output", "line is not an integer"),
            (record(line: "9223372036854775808"), "malformed-output", "line is not an integer"),
            (record(character: "[]"), "malformed-output", "character is not an integer"),
            (record(file: "1"), "malformed-output", "file is not a string"),
            (record(file: #""/repo/C.swift""#), "file-mismatch", "/repo/C.swift"),
            (record(rule: #""todo""#), "rule-mismatch", "todo"),
            (record(severity: #""Fatal""#), "finding-severity", "unknown swiftlint severity"),
            (record(reason: #""""#), "finding-content", "reason and type must be nonempty"),
            (record(type: #""""#), "finding-content", "reason and type must be nonempty"),
            (record() + "," + record(), "duplicate-finding", "swiftlint repeated a finding"),
            ("1", "malformed-output", "finding must be an object"),
            ("{}", "unconsumed-output", "swiftlint finding keys differ"),
            (record().replacing(#""type""#, with: #""kind""#), "unconsumed-output", "swiftlint finding keys differ"),
            (record().replacing("{", with: #"{"more":1,"#), "unconsumed-output", "swiftlint finding keys differ"),
        ])
        func `a record that cannot be a finding leaves the run unmeasured, and says why`(record: Swift.String, code: Swift.String, detail: Swift.String) {
            let measurement = Self.lint([record])
            #expect(Self.reasons(measurement) == [.init(code: code, detail: detail)])
            #expect(measurement.rules.applicable.isEmpty)
        }

        @Test func `output that is no list leaves the run unmeasured`() {
            for output in ["{}", "no json"] {
                let measurement = Measurement.lint(engine: Self.engine, subject: Self.subject(), rules: Self.rules, status: 0, output: output, diagnostics: "")
                #expect(Self.reasons(measurement)?.map(\.code) == ["malformed-output"])
            }
        }

        @Test func `a file whose name can be no path leaves the run unmeasured`() {
            let measurement = Self.lint([Self.record(file: #""/re\u0000po/A.swift""#)], of: Self.subject(root: "/re\u{0}po"))
            #expect(Self.reasons(measurement)?.map(\.code) == ["finding-location"])
        }

        @Test func `the status of the process agrees with the findings, or the run is unmeasured`() {
            let warned = Self.lint([Self.record()], status: 2)
            #expect(Self.reasons(warned) == [.init(code: "engine-status-mismatch", detail: "expected status 0, received 2")])
            let failed = Self.lint([Self.record(severity: #""Error""#)], status: 0)
            #expect(Self.reasons(failed) == [.init(code: "engine-status-mismatch", detail: "expected status 2, received 0")])
        }

        @Test func `a run without files or rules, or with words beside its output, is unmeasured`() {
            #expect(Self.reasons(Self.lint([], of: Self.subject([]))) == [.init(code: "zero-files", detail: "no source files")])
            #expect(Self.reasons(Self.lint([], rules: [])) == [.init(code: "zero-rules", detail: "no active rules")])
            #expect(Self.reasons(Self.lint([], diagnostics: "no config")) == [.init(code: "unexpected-diagnostics", detail: "no config")])
        }

        @Test(arguments: [[rule("line_length"), rule("colon")], [rule("colon"), rule("colon")], [rule("colon", of: .init("other"))], [rule("")]])
        func `rules out of order, repeated, unnamed or of another engine are refused`(_ rules: [Lint.Check.Rule.ID]) {
            #expect(Self.reasons(Self.lint([], rules: rules))?.map(\.code) == ["rule-profile"])
        }
    }
#endif
