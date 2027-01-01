#if Check
    import JSON
    import Lint_Check
    import Testing

    @Suite struct `Lint.Check.Repair.Evidence Tests` {
        typealias Evidence = Lint.Check.Repair.Evidence

        @Test func `each disposition has one written form, and is read back from it`() throws {
            let edits: [Evidence.Edit] = [
                .rewrite(path: "A", contents: "a"), .create(path: "B", contents: "b"), .move(from: "C", to: "D"), .delete(path: "E"),
            ]
            let forms: [(Evidence.Disposition, Swift.String)] = [
                (.unchanged, #"{"status":"unchanged"}"#),
                (
                    .edits(edits),
                    #"{"status":"edits","edits":[{"operation":"rewrite","path":"A","contents":"a"},{"operation":"create","path":"B","contents":"b"},"#
                        + #"{"operation":"move","from":"C","to":"D"},{"operation":"delete","path":"E"}]}"#
                ),
                (.refused(Fixture.reason), #"{"status":"refused","reason":\#(Fixture.reasonForm)}"#),
            ]
            for (disposition, form) in forms {
                #expect(try Fixture.form(disposition) == form)
                #expect(try Evidence.Disposition(jsonString: form) == disposition)
            }
        }

        @Test(arguments: [
            #"{"status":"edits"}"#, #"{"status":"refused"}"#, #"{"status":"unchanged","edits":[]}"#, #"{"status":"other"}"#,
            #"{"status":"edits","edits":[{"operation":"move","from":"C"}]}"#, #"{"status":"edits","edits":[{"operation":"delete","path":"E","contents":"e"}]}"#,
        ])
        func `a disposition or an edit whose parts contradict each other is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Evidence.Disposition(jsonString: text) }
        }

        @Test func `a finding without a repair is refused once for its file and rule`() {
            let other = Fixture.rule("other")
            let refused = Lint.Check.Repair.Capability.unavailable(Fixture.reason)
            let evidence = Evidence.refusals(for: [
                Fixture.finding(line: 1, repair: refused), Fixture.finding(line: 2, repair: refused), Fixture.finding(rule: other, repair: refused),
                Fixture.finding(path: "/repo/B.swift", repair: .automatic), Fixture.finding(path: nil, repair: refused),
            ])
            #expect(
                evidence == [
                    .init(file: "/repo/A.swift", rule: Fixture.rule, disposition: .refused(Fixture.reason)),
                    .init(file: "/repo/A.swift", rule: other, disposition: .refused(Fixture.reason)),
                ]
            )
            #expect(evidence.first?.id == .init(file: "/repo/A.swift", rule: Fixture.rule))
        }
    }
#endif
