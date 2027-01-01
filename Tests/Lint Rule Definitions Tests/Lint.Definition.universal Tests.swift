import Lint_Place

#if Rule
    import Lint
    import Lint_Rule
    import Lint_Rule_Concurrency
    import Lint_Rule_Definitions
    import Lint_Rule_Idiom
    import Lint_Rule_Memory
    import Lint_Rule_Package
    import Lint_Rule_Platform
    import Lint_Rule_Structure
    import Lint_Rule_Suppression
    import Lint_Rule_Testing
    import Lint_Rule_Throws
    import Testing

    @Suite
    struct `Lint.Definition.universal Tests` {
        static let detectors: [Lint.Rule] = [
            .`typed throws cannot use self error`,
            .`sending return conditional sendable state`,
            .`undeclared module import`,
            .`noncopyable error`,
            .`sendable struct with class member`,
            .`mock factory zero collision`,
            .`blocking call in async`,
            .`extension noncopyable constraint`,
            .`conflicting dependency url`,
            .`convention c representability`,
            .`borrowing self short circuit`,
            .`unchecked sendable categorization`,
            .`malformed suppression directive`,
            .`literal conformance shadows validating init`,
            .`enumerated with subscript`,
            .`unchecked sendable noncopyable`,
            .`redundant refinement`,
            .comment,
        ]

        @Test
        func `every rule has its detector, and no other rule is listed`() {
            let stated = Lint.Definition.universal.map(\.rule.id)
            #expect(stated.sorted() == Self.detectors.map(\.id.underlying).sorted())
            #expect(Swift::Set(stated).count == stated.count)
        }

        @Test(arguments: Lint.Definition.universal)
        func `a rule states one sentence, and shows a breach and code that is none`(definition: Lint.Definition) {
            let parts = definition.rule.statement.split(separator: "`", omittingEmptySubsequences: false)
            let prose = parts.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element).joined()
            #expect(definition.rule.statement.hasSuffix(".") && !prose.dropLast().contains(". "), "\(definition.rule.id)")
            #expect(definition.examples.contains { if case .breach = $0.outcome { true } else { false } }, "\(definition.rule.id)")
            #expect(definition.examples.contains { $0.outcome == .passes || $0.outcome == .outside }, "\(definition.rule.id)")
            #expect(definition.examples.allSatisfy { !$0.name.isEmpty }, "\(definition.rule.id)")
            #expect(Swift::Set(definition.examples.map(\.name)).count == definition.examples.count, "\(definition.rule.id)")
        }

        @Test(arguments: detectors)
        func `the detector finds each breach, passes the rest and still misses what the rule says it misses`(rule: Lint.Rule) {
            for outcome in rule.outcomes() { #expect(outcome.holds, "\(outcome)") }
        }
    }

    extension `Lint.Definition.universal Tests` {
        @Test(
            arguments: [
                ("Package.swift", true), ("Example/Package@swift-6.3.swift", true), ("Package@swift-6.3.txt", false), ("File.swift", false), ("/", false),
            ] as [(Lint.Place, Bool)]
        )
        func `undeclared imports are looked for in a manifest of any tools version`(place: Lint.Place, applies: Bool) {
            #expect(Lint.Definition.`undeclared module import`.applies(place) == applies)
        }
    }
#endif
