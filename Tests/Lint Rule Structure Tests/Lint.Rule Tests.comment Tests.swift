import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Structure

    enum `Lint.Rule Tests` {}

    extension `Lint.Rule Tests` {
        @Suite
        struct `comment Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension `Lint.Rule Tests`.`comment Tests` {
        static func lines(in source: String, file: Lint.Source.Name = "/Sources/X/File.swift") -> [String] {
            let parsed = Lint.Source.parsed(from: source, file: file)
            return Lint.Rule.comment.observe(parsed, .warning).findings.map { "\($0.location.line)" }
        }
    }

    extension `Lint.Rule Tests`.`comment Tests`.Unit {
        @Test
        func `controls hold`() {
            for outcome in Lint.Rule.comment.outcomes() {
                #expect(outcome.holds, "\(outcome)")
            }
        }

        @Test
        func `every comment kind is found on its own line`() {
            let source = """
                /// Documentation.
                struct Value {
                    // Line.
                    /* Block. */
                    let value = 1 // Trailing.
                }
                """
            #expect(`Lint.Rule Tests`.`comment Tests`.lines(in: source) == ["1", "3", "4", "5"])
        }
    }

    extension `Lint.Rule Tests`.`comment Tests`.`Edge Case` {
        @Test
        func `a directive and its reason are admitted inside a body`() {
            let source = """
                func f() {
                    // swift-linter:disable:next comment
                    // REASON: the reason.
                    let value = 1
                }
                """
            #expect(`Lint.Rule Tests`.`comment Tests`.lines(in: source).isEmpty)
        }

        @Test
        func `the tools version line is admitted only as written by SwiftPM`() {
            #expect(`Lint.Rule Tests`.`comment Tests`.lines(in: "// swift-tools-version: 6.4\nlet x = 1").isEmpty)
            #expect(`Lint.Rule Tests`.`comment Tests`.lines(in: "// tools version 6.4\nlet x = 1") == ["1"])
        }
    }

    extension `Lint.Rule Tests`.`comment Tests`.Unit {
        @Test
        func `the piece on the line above is found through indentation, never through a blank line`() {
            #expect(Lint.Rule.Comment.line([.lineComment("// A"), .newlines(1), .spaces(4), .lineComment("// B")], before: 3) == 0)
            #expect(Lint.Rule.Comment.line([.lineComment("// A"), .tabs(1), .carriageReturnLineFeeds(1), .lineComment("// B")], before: 3) == 0)
            #expect(Lint.Rule.Comment.line([.lineComment("// A"), .newlines(2), .lineComment("// B")], before: 2) == nil)
            #expect(Lint.Rule.Comment.line([.lineComment("// A"), .newlines(1), .spaces(4), .newlines(1), .lineComment("// B")], before: 4) == 1)
            #expect(Lint.Rule.Comment.line([.newlines(1), .lineComment("// B")], before: 1) == nil)
        }
    }

    extension `Lint.Rule Tests`.`comment Tests`.`Edge Case` {
        @Test(arguments: [Int.min, -1, 0])
        func `no piece stands above the first place or one before it`(index: Int) {
            #expect(Lint.Rule.Comment.line([.lineComment("// A"), .newlines(1)], before: index) == nil)
        }

        @Test(arguments: [2, 3, Int.max])
        func `every piece stands above a place past the last one`(index: Int) {
            #expect(Lint.Rule.Comment.line([.lineComment("// A"), .newlines(1)], before: index) == 0)
        }
    }
#endif
