import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Testing

    @Suite struct `Lint.Rule.rewritten Tests` {

        private static func rewritten(_ proposal: Lint.Rule.Repair.Proposal) -> Swift::String? {
            let rule = Lint.Rule(
                id: "repair",
                default: .warning,
                observe: Lint.Rule.measured { _, _ in [] },
                repair: { _ in proposal }
            )
            return rule.rewritten(Lint.Source.parsed(from: "", file: "File.swift"))
        }

        @Test
        func `a rule rewrites a file when its one edit gives that file new contents`() {
            #expect(Self.rewritten(.edits([.rewrite(path: "File.swift", contents: "struct A {}")])) == "struct A {}")
            #expect(Self.rewritten(.edits([.rewrite(path: "Other.swift", contents: "struct A {}")])) == nil)
            #expect(Self.rewritten(.edits([.delete(path: "File.swift")])) == nil)
            #expect(Self.rewritten(.unchanged) == nil)
        }

        @Test
        func `a chosen tag is a raw tag`() {
            let source = Lint.Source.parsed(
                from: "let value = unsafeBitCast(flag ? one : two, to: UnownedJob.self)",
                file: "/Example/Tests/Mock.swift"
            )
            #expect(Lint.Rule.`mock factory zero collision`.observe(source, .warning).findings.count == 1)
        }
    }

    extension `Lint.Rule.rewritten Tests` {
        @Test
        func `a source whose name is no path keeps the name and stands where an unnamed source does`() {
            let unnamed = Lint.Source.parsed(from: "", file: "")
            #expect(unnamed.file.name.id.isEmpty)
            #expect(unnamed.path == "test.swift")
            let placed = Lint.Source.parsed(from: "", file: "", path: "Sources/A/A.swift")
            #expect(placed.path == "Sources/A/A.swift")
            #expect(placed.file.name.path == "Sources/A/A.swift")
        }
    }
#endif
