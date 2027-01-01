#if Check
    import Git
    import JSON
    import Lint_Check
    import Testing
    import Version

    @Suite struct `Lint.Check.Artifact Tests` {
        typealias Artifact = Lint.Check.Artifact

        static let generated = Artifact.Provenance.generated(
            .init(owner: .init("rule"), input: "Policy.json", revision: .init("7"), digest: .init("ab"))
        )
        static let generatedForm =
            #"{"status":"generated","binding":{"owner":"rule","input":"Policy.json","revision":"7","digest":"ab"}}"#

        static func control(_ expectation: Lint.Rule.Control.Expectation) -> Artifact.Purpose {
            .control(.init(identity: "long line", predicate: Fixture.rule, expectation: expectation))
        }

        static func controlForm(_ expectation: Swift.String) -> Swift.String {
            #"{"role":"control","control":{"identity":"long line","predicate":\#(Fixture.ruleForm),"expectation":\#(expectation)}}"#
        }

        @Test func `each provenance has one written form, and is read back from it`() throws {
            for (value, form) in [(Artifact.Provenance.authored, #"{"status":"authored"}"#), (Self.generated, Self.generatedForm)] {
                #expect(try Fixture.form(value) == form)
                #expect(try Artifact.Provenance(jsonString: form) == value)
            }
        }

        @Test func `each purpose has one written form, and is read back from it`() throws {
            let forms: [(Artifact.Purpose, Swift.String)] = [
                (.governedSource, #"{"role":"governed-source"}"#),
                (.generatedPolicy, #"{"role":"generated-policy"}"#),
                (Self.control(.clean), Self.controlForm(#"{"status":"clean"}"#)),
                (Self.control(.findings(2)), Self.controlForm(#"{"status":"findings","count":2}"#)),
            ]
            for (value, form) in forms {
                #expect(try Fixture.form(value) == form)
                #expect(try Artifact.Purpose(jsonString: form) == value)
            }
        }

        @Test func `an artifact is written with its path, kind, purpose, provenance and digest`() throws {
            let artifact = Artifact(path: "Sources/A.swift", kind: .swift, purpose: .governedSource, provenance: .authored, digest: .init("00"))
            let form =
                #"{"path":"Sources/A.swift","kind":"swift","purpose":{"role":"governed-source"},"provenance":{"status":"authored"},"digest":"00"}"#
            #expect(try Fixture.form(artifact) == form)
            #expect(try Artifact(jsonString: form) == artifact)
        }

        @Test func `each verdict has one written form, and is read back from it`() throws {
            let forms: [(Artifact.Verdict, Swift.String)] = [
                (.clean, #"{"status":"clean"}"#),
                (.findings([Fixture.reason]), #"{"status":"findings","reasons":[\#(Fixture.reasonForm)]}"#),
                (.unmeasured([Fixture.reason]), #"{"status":"unmeasured","reasons":[\#(Fixture.reasonForm)]}"#),
            ]
            for (value, form) in forms {
                #expect(try Fixture.form(value) == form)
                #expect(try Fixture.form(try Artifact.Verdict(jsonString: form)) == form)
            }
        }

        @Test func `evidence of an artifact is written with what was found and what was expected`() throws {
            let evidence = Artifact.Evidence(
                subject: "rule-codes/example",
                artifact: .init(path: "A.yml", kind: .configuration, purpose: .generatedPolicy, provenance: .authored, digest: .init("00")),
                predicate: Fixture.rule,
                actual: .init(digest: .init("00"), schema: .init("1")),
                expected: .init(digest: .init("01"), schema: .init("2")),
                verdict: .clean
            )
            let artifact =
                #"{"path":"A.yml","kind":"configuration","purpose":{"role":"generated-policy"},"provenance":{"status":"authored"},"digest":"00"}"#
            let form =
                #"{"subject":"rule-codes/example","artifact":\#(artifact),"predicate":\#(Fixture.ruleForm),"#
                + #""actual":{"digest":"00","schema":"1"},"expected":{"digest":"01","schema":"2"},"verdict":{"status":"clean"}}"#
            #expect(try Fixture.form(evidence) == form)
            #expect(try Fixture.form(try Artifact.Evidence(jsonString: form)) == form)
        }

        @Test(arguments: [#"{"status":"generated"}"#, #"{"status":"lost"}"#, generatedForm.replacing("generated", with: "authored")])
        func `a provenance whose parts contradict each other is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Artifact.Provenance(jsonString: text) }
        }

        @Test(arguments: [#"{"role":"control"}"#, #"{"role":"other"}"#, controlForm(#"{"status":"clean"}"#).replacing(#""role":"control""#, with: #""role":"governed-source""#)])
        func `a purpose whose parts contradict each other is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Artifact.Purpose(jsonString: text) }
        }

        @Test(arguments: [#"{"status":"clean","count":0}"#, #"{"status":"findings"}"#, #"{"status":"other"}"#])
        func `an expectation whose parts contradict each other is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Lint.Rule.Control.Expectation(jsonString: text) }
        }

        @Test(arguments: [
            #"{"status":"findings"}"#, #"{"status":"findings","reasons":[]}"#, #"{"status":"unmeasured","reasons":[]}"#,
            #"{"status":"clean","reasons":[]}"#,
        ])
        func `a verdict without the reasons it needs, or with some it cannot have, is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Artifact.Verdict(jsonString: text) }
        }

        @Test func `kinds are ordered by their names`() {
            #expect(Artifact.Kind.configuration < .swift)
            #expect(!(Artifact.Kind.swift < .configuration))
            #expect(!(Artifact.Kind.swift < .swift))
        }
    }
#endif
