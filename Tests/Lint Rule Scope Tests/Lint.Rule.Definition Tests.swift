import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftSyntax
    import Testing

    @Suite
    struct `Lint.Rule.Definition Tests` {
        static let definition = Lint.Definition(
            Rule::Rule(
                "one letter",
                statement: "A constant has a name of more than one letter.",
                reason: "One letter says nothing.",
                basis: .judgement(nil),
                fix: "name what it holds",
                check: .detector(sees: "a `let` with one letter", repair: .cheap)
            ),
            applies: .all([.not(.tests), .imports("Shop", where: { $0 == "Shop" })]),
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
                let observation = Self.observe(control.source, at: control.path.portable)
                #expect(observation.findings.count == control.expectation.count, "\(control.id)")
                #expect(observation.applicability == control.applicability, "\(control.id)")
            }
        }

        @Test
        func `a finding has the message of the definition, the severity asked for and the place of the site`() {
            let finding = Self.observe("import Shop\n\nlet a = 1", at: "Sources/A/A.swift").findings.first
            #expect(finding?.message == Self.definition.rule.message("`a` is one letter."))
            #expect(finding?.severity == .error)
            #expect(finding?.identifier == "one letter")
            #expect(finding?.location.line == 3)
        }

        @Test
        func `another severity or a narrower path keeps the definition`() {
            #expect(Self.rule.with(default: .error).definition?.rule.id == "one letter")
            #expect(Self.rule.pinned(to: .error).definition?.rule.id == "one letter")
        }

        @Test
        func `a rule reads the repository it is located in, and an example keeps its own`() {
            let atom = Lint.Place.Repository("a", kind: "atom")
            let standard = Lint.Place.Repository("a", kind: "standard")
            let definition = Lint.Definition(
                Rule::Rule(
                    "atom only",
                    statement: "An atom is empty.",
                    reason: nil,
                    basis: .unstated,
                    fix: nil,
                    check: .detector(sees: "the file", repair: .cheap)
                ),
                applies: .holds(Guidance.Fact("in an atom", test: Predicate { $0.repository?.kind == "atom" })),
                examples: [
                    .breach("in an atom", at: Lint.Place("Sources/A/A.swift", in: atom), "let a = 1"),
                    .outside("in a standard", at: Lint.Place("Sources/A/A.swift", in: standard), "let a = 1"),
                ]
            )
            let rule = Lint.Rule(definition) { source in
                [Lint.Rule.Site(source.tree, here: "`\(source.place.repository?.name ?? "")` is not.")]
            }
            #expect(!Self.observe("let a = 1", at: "Sources/A/A.swift", rule).applicability.isApplicable)
            #expect(!Self.observe("let a = 1", at: "Sources/A/A.swift", rule.located(in: standard)).applicability.isApplicable)
            let located = rule.located(in: atom)
            #expect(Self.observe("let a = 1", at: "Sources/A/A.swift", located).findings.map(\.message) == ["[atom only]: An atom is empty. `a` is not."])
            #expect(located.definition?.rule.id == "atom only")
            for rule in [rule, located, rule.located(in: standard)] {
                for outcome in rule.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }

        @Test
        func `an example's surroundings reach its control, and a rule keeps its repair and suppression`() {
            let place = Lint.Place(
                "Package.swift",
                beside: Lint.Place.Surroundings(files: ["Sources/A/A.swift": "import B"], license: .absent, documents: ["README.md"])
            )
            let definition = Lint.Definition(
                Rule::Rule(
                    "licensed",
                    statement: "A package has a licence.",
                    reason: nil,
                    basis: .unstated,
                    fix: nil,
                    check: .detector(sees: "the licence file", repair: .cheap)
                ),
                applies: .always,
                examples: [.breach("without a licence", at: place, "let package = 1")]
            )
            let rule = Lint.Rule(
                definition,
                suppression: .next,
                repair: { _ in .unchanged },
                sites: { source in
                    source.place.surroundings.license == .absent && !source.index.imports.isEmpty
                        && source.place.surroundings.documents == ["README.md"]
                        ? [Lint.Rule.Site(source.tree)] : []
                }
            )
            for outcome in rule.outcomes() { #expect(outcome.holds, "\(outcome)") }
            #expect(rule.suppression == .next)
            #expect(rule.repair(Lint.Source.parsed(from: "let a = 1", file: Lint.Source.Name("Package.swift"))) == .unchanged)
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
            #expect(Guidance.Condition<Lint.Place>.directory("Sources")(place))
            #expect(Lint.Place("Package.swift").target == nil)
            #expect(!Guidance.Condition<Lint.Place>.directory("Package.swift")(Lint.Place("Package.swift")))
        }

        @Test
        func `an example knows the types its own file declares`() {
            let rule = Lint.Rule(
                id: "declared type",
                default: .warning,
                controls: [.init(id: "declared type own", source: "enum Own {}", path: "Sources/Own/Own.swift", expectation: .findings(1))],
                observe: Lint.Rule.measured { source, severity in
                    source.types.contains("Own")
                        ? [source.record(at: source.tree, severity: severity, identifier: "declared type", message: "declared")] : []
                }
            )
            #expect(rule.outcomes().map(\.holds) == [true])
        }
    }
#endif
