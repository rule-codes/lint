#if Check
    import JSON
    import Lint_Check
    import Testing

    @Suite struct `Lint.Check.Finding Tests` {
        typealias Finding = Lint.Check.Finding

        static func form(
            line: Swift.String = "3",
            column: Swift.String = "7",
            severity: Swift.String = "error",
            path: Swift.String = #""/repo/A.swift""#,
            repair: Swift.String = #"{"state":"automatic"}"#
        ) -> Swift.String {
            #"{"rule":\#(Fixture.ruleForm),"fileID":"A.swift","filePath":\#(path),"line":"\#(line)","column":"\#(column)","#
                + #""severity":"\#(severity)","identifier":"line_length","message":"too long","repair":\#(repair)}"#
        }

        @Test func `each severity has one written form, and is read back from it`() throws {
            let severities: [(Diagnostic.Severity, Swift.String)] = [(.error, "error"), (.warning, "warning"), (.note, "note"), (.remark, "remark")]
            for (severity, name) in severities {
                let (finding, form) = (Fixture.finding(severity: severity), Self.form(severity: name))
                #expect(try Fixture.form(finding) == form)
                #expect(try Finding(jsonString: form) == finding)
            }
        }

        @Test func `each repair has one written form, and is read back from it`() throws {
            let repairs: [(Lint.Check.Repair.Capability, Swift.String)] = [
                (.automatic, #"{"state":"automatic"}"#),
                (.guarded, #"{"state":"guarded"}"#),
                (.transactional, #"{"state":"transactional"}"#),
                (.unavailable(Fixture.reason), #"{"state":"unavailable","reason":\#(Fixture.reasonForm)}"#),
            ]
            for (repair, text) in repairs {
                let (finding, form) = (Fixture.finding(repair: repair), Self.form(repair: text))
                #expect(try Fixture.form(finding) == form)
                #expect(try Finding(jsonString: form) == finding)
            }
        }

        @Test func `a finding without a path is written with a null`() throws {
            let (finding, form) = (Fixture.finding(path: nil), Self.form(path: "null"))
            #expect(try Fixture.form(finding) == form)
            #expect(try Finding(jsonString: form) == finding)
        }

        @Test(arguments: [
            form(line: "-1"), form(column: "-1"), form(line: "x"), form(column: ""), form(line: "18446744073709551616"), form(severity: "fatal"),
            form(path: #""""#), form(repair: #"{"state":"unavailable"}"#), form(repair: #"{"state":"guarded","reason":\#(Fixture.reasonForm)}"#),
        ])
        func `a location, severity, path or repair that cannot be is refused`(_ text: Swift.String) {
            #expect(throws: JSON.Error.self) { try Finding(jsonString: text) }
        }

        @Test func `the largest line and column are read`() throws {
            let largest = "18446744073709551615"
            let location = try Finding(jsonString: Self.form(line: largest, column: largest)).diagnostic.location
            #expect(location.line.description == largest)
            #expect(location.column.description == largest)
        }

        @Test func `a demoted finding is a warning, and the same in all else`() {
            #expect(Fixture.finding(severity: .error).demoted == Fixture.finding(severity: .warning))
        }
    }
#endif
