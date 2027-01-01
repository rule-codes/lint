#if Check
    import JSON
    import Path
    import Lint_Check

    enum Fixture {
        static let engine = Lint.Check.Engine.ID("swiftlint")
        static let rule = Lint.Check.Rule.ID(engine: engine, token: "line_length")
        static let reason = Lint.Check.Reason(code: "stopped", detail: "no output")

        static let ruleForm = #"{"engine":"swiftlint","token":"line_length"}"#
        static let reasonForm = #"{"code":"stopped","detail":"no output"}"#

        static func form<Value: JSON.Coded>(_ value: Value) throws(JSON.Error) -> Swift.String { try Value.serialize(value).serialize() }

        static func rule(_ token: Swift.String, of engine: Swift.String = "swiftlint") -> Lint.Check.Rule.ID {
            .init(engine: .init(engine), token: token)
        }

        static func finding(
            _ file: Swift.String = "A.swift",
            line: Swift.UInt = 3,
            rule: Lint.Check.Rule.ID = Self.rule,
            severity: Diagnostic.Severity = .error,
            path: Path? = "/repo/A.swift",
            repair: Lint.Check.Repair.Capability = .automatic
        ) -> Lint.Check.Finding {
            .init(
                rule: rule,
                diagnostic: .init(
                    location: .init(fileID: file, filePath: path, line: .init(line), column: 7),
                    severity: severity,
                    identifier: rule.token,
                    message: "too long"
                ),
                repair: repair
            )
        }
    }
#endif
