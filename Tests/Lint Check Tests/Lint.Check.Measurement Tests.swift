#if Check
    import JSON
    import Lint_Check
    import Testing

    @Suite struct `Lint.Check.Measurement Tests` {
        typealias Measurement = Lint.Check.Measurement
        typealias Observation = Lint.Check.Rule.Observation

        static let subject = Lint.Check.Subject(identity: "rule-codes/example", root: "/repo", artifacts: [])

        static func measurement(
            _ verdict: Measurement.Verdict,
            files: [Swift.String] = ["A.swift"],
            observations: [Observation] = [],
            suppressions: [Lint.Check.Finding] = [],
            repairs: [Lint.Check.Repair.Evidence] = [],
            controls: [Lint.Check.Rule.Control.Evidence] = []
        ) -> Measurement {
            .init(
                engine: Fixture.engine,
                subject: subject,
                rules: .init(active: [Fixture.rule], applicable: []),
                files: files,
                observations: observations,
                suppressions: suppressions,
                repairs: repairs,
                controls: controls,
                verdict: verdict
            )
        }

        static func control(_ identity: Swift.String, _ rule: Lint.Check.Rule.ID) -> Lint.Check.Rule.Control.Evidence {
            .init(identity: identity, rule: rule, expectation: .findings(1), actualFindings: 1, verdict: .clean)
        }

        static func findings(_ measurement: Measurement) -> [Lint.Check.Finding]? {
            guard case .findings(let findings) = measurement.verdict else { return nil }
            return findings
        }

        @Test func `a measurement is written with all it holds, and is read back from that`() throws {
            let measurement = Self.measurement(
                .unmeasured([Fixture.reason]),
                observations: [
                    .init(file: "A.swift", rule: Fixture.rule, applicable: true, coverage: .measured),
                    .init(file: "B.swift", rule: Fixture.rule, applicable: false, coverage: .unmeasured(Fixture.reason)),
                ],
                repairs: [.init(file: "A.swift", rule: Fixture.rule, disposition: .unchanged)],
                controls: [Self.control("long line", Fixture.rule)]
            )
            let (rule, reason) = (Fixture.ruleForm, Fixture.reasonForm)
            let form =
                #"{"engine":"swiftlint","subject":{"identity":"rule-codes/example","root":"/repo","artifacts":[]},"activeRules":[\#(rule)],"applicableRules":[],"#
                + #""files":["A.swift"],"observations":[{"file":"A.swift","rule":\#(rule),"applicable":true,"coverage":{"status":"measured"}},"#
                + #"{"file":"B.swift","rule":\#(rule),"applicable":false,"coverage":{"status":"unmeasured","reason":\#(reason)}}],"suppressions":[],"#
                + #""repairs":[{"file":"A.swift","rule":\#(rule),"disposition":{"status":"unchanged"}}],"#
                + #""controls":[{"identity":"long line","rule":\#(rule),"expectation":{"status":"findings","count":1},"actualFindings":1,"verdict":{"status":"clean"}}],"#
                + #""verdict":{"state":"unmeasured","reasons":[\#(reason)]}}"#
            #expect(try Fixture.form(measurement) == form)
            #expect(try Fixture.form(try Measurement(jsonString: form)) == form)
        }

        @Test func `each verdict has one written form, and is read back from it`() throws {
            let finding = Fixture.finding()
            let forms: [(Measurement.Verdict, Swift.String)] = try [
                (.clean, #"{"state":"clean"}"#),
                (.findings([finding]), #"{"state":"findings","findings":[\#(Fixture.form(finding))]}"#),
                (.unmeasured([Fixture.reason]), #"{"state":"unmeasured","reasons":[\#(Fixture.reasonForm)]}"#),
                (.notRequested, #"{"state":"not-requested"}"#),
            ]
            for (verdict, form) in forms {
                #expect(try Fixture.form(verdict) == form)
                #expect(try Fixture.form(try Measurement.Verdict(jsonString: form)) == form)
            }
        }

        @Test(arguments: [
            #"{"state":"findings"}"#, #"{"state":"findings","findings":[]}"#, #"{"state":"unmeasured","reasons":[]}"#, #"{"state":"clean","reasons":[]}"#,
            #"{"state":"other"}"#,
        ])
        func `a verdict without the parts it needs, or with some it cannot have, is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Measurement.Verdict(jsonString: text) }
        }

        @Test(arguments: [#"{"status":"unmeasured"}"#, #"{"status":"measured","reason":\#(Fixture.reasonForm)}"#, #"{"status":"other"}"#])
        func `a coverage whose parts contradict each other is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Lint.Check.Rule.Coverage(jsonString: text) }
        }

        @Test func `what a measurement holds has one order, however it was given`() throws {
            let (a, b) = (Fixture.rule("a"), Fixture.rule("b"))
            let observations = [("A", a), ("A", b), ("B", a)].map { Observation(file: $0, rule: $1, applicable: true, coverage: .measured) }
            let suppressions = [
                Fixture.finding("A", line: 1, rule: a), Fixture.finding("A", line: 1, rule: b), Fixture.finding("A", line: 2, rule: a),
                Fixture.finding("B", line: 1, rule: a),
            ]
            let repairs = [("A", a), ("A", b), ("B", a)].map { Lint.Check.Repair.Evidence(file: $0, rule: $1, disposition: .unchanged) }
            let controls = [Self.control("1", a), Self.control("2", a), Self.control("1", b), Self.control("1", Fixture.rule("a", of: "zlint"))]
            let measurement = Self.measurement(
                .clean,
                files: ["B", "A"],
                observations: observations.reversed(),
                suppressions: suppressions.reversed(),
                repairs: repairs.reversed(),
                controls: controls.reversed()
            )
            #expect(measurement.files == ["A", "B"])
            #expect(measurement.observations == observations)
            #expect(measurement.suppressions == suppressions)
            #expect(measurement.repairs == repairs)
            #expect(try measurement.controls.map(Fixture.form) == controls.map(Fixture.form))
        }

        @Test func `demoting makes the chosen errors warnings, and leaves every other finding`() {
            let findings = [Fixture.finding("A"), Fixture.finding("B"), Fixture.finding("A", severity: .note)]
            let demoted = Self.measurement(.findings(findings)).demoting { $0.diagnostic.location.file.id == "A" }
            #expect(Self.findings(demoted) == [Fixture.finding("A", severity: .warning), findings[1], findings[2]])
        }

        @Test func `suppressing moves the chosen findings to the suppressions`() throws {
            let (earlier, chosen, kept) = (Fixture.finding("A"), Fixture.finding("B"), Fixture.finding("C"))
            let measurement = Self.measurement(.findings([kept, chosen]), suppressions: [earlier])
            let suppressed = measurement.suppressing { $0 == chosen }
            #expect(Self.findings(suppressed) == [kept])
            #expect(suppressed.suppressions == [earlier, chosen])
            #expect(try Fixture.form(measurement.suppressing { _ in false }) == Fixture.form(measurement))
        }

        @Test func `a measurement whose every finding is suppressed is clean`() throws {
            let suppressed = Self.measurement(.findings([Fixture.finding()])).suppressing { _ in true }
            #expect(try Fixture.form(suppressed.verdict) == #"{"state":"clean"}"#)
        }

        @Test func `without findings there is nothing to demote or suppress`() throws {
            let measurement = Self.measurement(.unmeasured([Fixture.reason]))
            #expect(try Fixture.form(measurement.demoting { _ in true }) == Fixture.form(measurement))
            #expect(try Fixture.form(measurement.suppressing { _ in true }) == Fixture.form(measurement))
        }
    }
#endif
