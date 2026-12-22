#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftSyntax
    import Testing

    @Suite
    struct `Lint.Rule.Definition Tests` {
        static let definition = Guidance.Rule<Lint.Place>(
            "one letter",
            statement: "A constant has a name of more than one letter.",
            reason: "One letter says nothing.",
            basis: .judgement(nil),
            fix: "name what it holds",
            applies: .all([.not(.tests), .imports("Shop", where: { $0 == "Shop" })]),
            check: .detector(sees: "a `let` with one letter", repair: .cheap),
            examples: [
                .breach("constant", at: "Sources/A/A.swift", "import Shop\nlet a = 1"),
                .passes("long name", at: "Sources/A/A.swift", "import Shop\nlet age = 1"),
                .outside("test file", at: "Tests/A Tests/A.swift", "import Shop\nlet a = 1"),
                .outside("without the module", at: "Sources/A/A.swift", "let a = 1"),
                .missed("variable", at: "Sources/A/A.swift", why: "only `let` is read", "import Shop\nvar a = 1"),
            ]
        )

        static let rule = Lint.Rule(definition) { source in
            source.tree.statements.compactMap { statement in
                guard let node = statement.item.as(VariableDeclSyntax.self), node.bindingSpecifier.text == "let", let name = node.bindings.first?.pattern.trimmedDescription,
                    name.count == 1
                else { return nil }
                return Lint.Rule.Site(node, found: "`\(name)` is one letter.")
            }
        }

        static func observe(_ source: Swift::String, at path: Swift::String, _ rule: Lint.Rule = rule) -> Lint.Rule.Observation {
            rule.observe(Lint.Source.parsed(from: source, file: Lint.Source.Name(path)), .error)
        }

        @Test
        func `the rule carries its definition and every example becomes a control`() {
            #expect(Self.rule.id == "one letter")
            #expect(Self.rule.controls.map(\.id.underlying).first == "one letter constant")
            #expect(Self.rule.controls.count == Self.definition.examples.count)
            for control in Self.rule.controls {
                let observation = Self.observe(control.source, at: control.path.underlying)
                #expect(observation.findings.count == control.expectation.count, "\(control.id)")
                #expect(observation.applicability == control.applicability, "\(control.id)")
            }
        }

        @Test
        func `a finding has the message of the definition, the severity asked for and the place of the site`() {
            let finding = Self.observe("import Shop\n\nlet a = 1", at: "Sources/A/A.swift").findings.first
            #expect(finding?.message == Self.definition.message("`a` is one letter."))
            #expect(finding?.severity == .error)
            #expect(finding?.identifier == "one letter")
            #expect(finding?.location.line == 3)
        }

        @Test
        func `another severity or a narrower path keeps the definition`() {
            #expect(Self.rule.with(default: .error).definition?.id == "one letter")
            #expect(Self.rule.pinned(to: .error).definition?.id == "one letter")
        }

        @Test
        func `a detector that cannot judge a file makes the rule inapplicable there`() {
            let rule = Lint.Rule(Self.definition) { _ in nil }
            #expect(!Self.observe("import Shop\nlet a = 1", at: "Sources/A/A.swift", rule).applicability.isApplicable)
        }

        @Test
        func `a place knows the modules its file imports, also under a condition`() {
            let source = "public import A\n#if os(macOS)\nimport B.C\n#else\nimport struct D.E\n#endif\nlet a = 1"
            let place = Lint.Source.parsed(from: source, file: Lint.Source.Name("Sources/A B/C/D.swift")).place
            #expect(place.imports == ["A", "B", "D"])
            #expect(place.target == "A B")
            #expect(place.directory == "Sources")
            #expect(Lint.Place("Package.swift").target == nil)
            #expect(Lint.Place("Package.swift").directory == nil)
        }
    }
#endif
