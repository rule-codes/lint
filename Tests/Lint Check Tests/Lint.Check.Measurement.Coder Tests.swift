#if Check
    import JSON
    import Lint_Check
    import Testing

    @Suite struct `Lint.Check.Measurement.Coder Tests` {
        typealias Shape = JSON.Shape

        static func object(_ members: (Swift.String, Shape)..., optional: [(Swift.String, Shape)] = []) -> Shape {
            .object(
                members.map { .init(key: $0, shape: $1, isRequired: true) } + optional.map { .init(key: $0, shape: .optional($1), isRequired: false) }
            )
        }

        static let rule = object(("engine", .string), ("token", .string))
        static let reason = object(("code", .string), ("detail", .string))
        static let reasoned = object(("status", .string), optional: [("reasons", .array(reason))])
        static let expectation = object(("status", .string), optional: [("count", .integer)])
        static let kind = Lint.Check.Artifact.Kind.shape

        static let generated = object(("owner", .string), ("input", .string), ("revision", .string), ("digest", .string))
        static let control = object(("identity", .string), ("predicate", rule), ("expectation", expectation))
        static let artifact = object(
            ("path", .string),
            ("kind", kind),
            ("purpose", object(("role", .string), optional: [("control", control)])),
            ("provenance", object(("status", .string), optional: [("binding", generated)])),
            ("digest", .string)
        )
        static let finding = object(
            ("rule", rule),
            ("fileID", .string),
            ("filePath", .optional(.string)),
            ("line", .string),
            ("column", .string),
            ("severity", .string),
            ("identifier", .string),
            ("message", .string),
            ("repair", object(("state", .string), optional: [("reason", reason)]))
        )
        static let edit = object(
            ("operation", .string),
            optional: [("path", .string), ("from", .string), ("to", .string), ("contents", .string)]
        )

        @Test func `the shape of a measurement names every member it is written with`() {
            let subject = Self.object(("identity", .string), ("root", .string), ("artifacts", .array(Self.artifact)))
            let observation = Self.object(
                ("file", .string),
                ("rule", Self.rule),
                ("applicable", .boolean),
                ("coverage", Self.object(("status", .string), optional: [("reason", Self.reason)]))
            )
            let disposition = Self.object(("status", .string), optional: [("edits", .array(Self.edit)), ("reason", Self.reason)])
            let repair = Self.object(("file", .string), ("rule", Self.rule), ("disposition", disposition))
            let control = Self.object(
                ("identity", .string),
                ("rule", Self.rule),
                ("expectation", Self.expectation),
                ("actualFindings", .integer),
                ("verdict", Self.reasoned)
            )
            let verdict = Self.object(("state", .string), optional: [("findings", .array(Self.finding)), ("reasons", .array(Self.reason))])
            #expect(
                Lint.Check.Measurement.shape
                    == Self.object(
                        ("engine", .string),
                        ("subject", subject),
                        ("activeRules", .array(Self.rule)),
                        ("applicableRules", .array(Self.rule)),
                        ("files", .array(.string)),
                        ("observations", .array(observation)),
                        ("suppressions", .array(Self.finding)),
                        ("repairs", .array(repair)),
                        ("controls", .array(control)),
                        ("verdict", verdict)
                    )
            )
        }

        @Test func `the shape of evidence of an artifact names the digest and schema found and expected`() {
            let identity = Self.object(("digest", .string), ("schema", .string))
            #expect(
                Lint.Check.Artifact.Evidence.shape
                    == Self.object(
                        ("subject", .string),
                        ("artifact", Self.artifact),
                        ("predicate", Self.rule),
                        ("actual", identity),
                        ("expected", identity),
                        ("verdict", Self.reasoned)
                    )
            )
        }
    }
#endif
