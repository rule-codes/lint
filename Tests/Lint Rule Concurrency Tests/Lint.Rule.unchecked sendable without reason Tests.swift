#if Rule
    import Lint
    import Lint_Engine
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing
    import Text

    @testable import Lint_Rule_Concurrency

    extension `Lint.Rule Tests` {
        @Suite struct `unchecked sendable without reason Tests` {
            static let rule = Lint.Rule.`unchecked sendable without reason`

            static func findings(_ source: Swift::String, file: Swift::String = "Sources/Consumer/File.swift") -> [Diagnostic.Record] {
                let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name(file))
                return rule.observe(parsed, .warning).findings
            }

            @Test func `an unchecked conformance is a finding`() {
                #expect(Self.findings("final class Box: @unchecked Sendable { var x = 0 }").count == 1)
                #expect(Self.findings("struct Box<T>: Equatable, @unchecked Sendable { var x: T }").count == 1)
                #expect(Self.findings("extension Box: @unchecked Swift.Sendable {}").count == 1)
                #expect(Self.findings("enum E { final class Inner: @unchecked Sendable {} }").count == 1)
            }

            @Test func `a type whose stored properties are all let gets the remove-unchecked hint`() {
                let hinted = Self.findings("final class Box: @unchecked Sendable { let x: Int\nvar y: Int { x } }")
                #expect(hinted.map(\.message) == [Self.rule.definition?.rule.message(case: "immutable") ?? ""])
                let extended = Self.findings("struct Box { let x: Int }\nextension Box: @unchecked Sendable {}")
                #expect(extended.map(\.message) == [Self.rule.definition?.rule.message(case: "immutable") ?? ""])
                let mutable = Self.findings("final class Box: @unchecked Sendable { var x = 0 }")
                #expect(mutable.map(\.message) == [Self.rule.definition?.rule.message(case: "without reason") ?? ""])
                let open = Self.findings("class Box: @unchecked Sendable { let x = 0 }")
                #expect(open.map(\.message) == [Self.rule.definition?.rule.message(case: "without reason") ?? ""])
            }

            @Test func `a checked conformance and a test are not findings`() {
                #expect(Self.findings("final class Box: Sendable { let m = Mutex(0) }").isEmpty)
                #expect(Self.findings("final class Box: @unchecked Sendable { var x = 0 }", file: "Tests/Consumer Tests/Box.swift").isEmpty)
            }

            @Test func `disable next with a reason is sanctioned`() {
                let source = """
                    // swift-linter:disable:next unchecked sendable without reason
                    // REASON: the lock owns every mutable field.
                    final class Box: @unchecked Sendable { let lock = Lock(0) }
                    """
                let tree = Parser.parse(source: source)
                let suppression = Lint.Suppression.scan(tree: tree, converter: SourceLocationConverter(fileName: "test.swift", tree: tree))
                let line = Self.findings(source).first?.location.line
                #expect(line == 3)
                #expect(suppression.suppresses(line: Text.Line.Number(3), rule: Self.rule.id, sanctioned: Self.rule.suppression))
            }

            @Test func `the rule's controls hold`() {
                for outcome in Self.rule.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }
    }

    extension `Lint.Rule Tests`.`unchecked sendable without reason Tests` {
        @Test func `a conformance with a SAFETY comment directly above is not a finding`() {
            #expect(Self.findings("// SAFETY: the lock owns every mutable field.\nfinal class Box: @unchecked Sendable { var x = 0 }").isEmpty)
            #expect(Self.findings("// SAFETY: the pointer is immutable after init.\nextension Box: @unchecked Sendable {}").isEmpty)
        }

        @Test func `a conformance without a SAFETY comment is a finding`() {
            #expect(Self.findings("// the lock owns every mutable field.\nfinal class Box: @unchecked Sendable { var x = 0 }").count == 1)
            #expect(Self.findings("// SAFETY: unrelated.\n\nextension Box: @unchecked Sendable {}").count == 1)
        }
    }

    extension `Lint.Rule Tests`.`unchecked sendable without reason Tests` {
        static func cases(_ source: Swift::String) -> [Swift::Bool] {
            `Concurrency Unchecked Sendable`(in: Parser.parse(source: source)).conformances.map(\.immutable)
        }

        @Test func `a type is immutable when it stores nothing that changes`() {
            #expect(Self.cases("struct S: @unchecked Sendable { let a = 1 }") == [true])
            #expect(Self.cases("struct S: @unchecked Sendable { static var b = 1\nlet a = 1 }") == [true])
            #expect(Self.cases("struct S: @unchecked Sendable { let a = 1\nvar c: Int { a } }") == [true])
            #expect(Self.cases("struct S: @unchecked Sendable { let a = 1\nvar c: Int { get { a } } }") == [true])
            #expect(Self.cases("struct S: @unchecked Sendable { var c = 1 { didSet {} } }") == [false])
            #expect(Self.cases("struct S: @unchecked Sendable { var c = 1 }") == [false])
            #expect(Self.cases("class S: @unchecked Sendable { let a = 1 }") == [false])
            #expect(Self.cases("final class S: @unchecked Sendable { let a = 1 }") == [true])
        }

        @Test func `conformances come in the order of the file, an extension's too`() {
            #expect(Self.cases("extension A: @unchecked Sendable {}\nstruct A { let a = 1 }\nstruct B: @unchecked Sendable { var b = 1 }") == [true, false])
            #expect(Self.cases("extension [Int]: @unchecked Sendable {}") == [false])
        }

        @Test func `the reason stands above the declaration, through comments and attributes`() {
            let type = "final class C: @unchecked Sendable { var n = 0 }"
            #expect(Self.findings("// SAFETY: one lock.\n\(type)").count == 0)
            #expect(Self.findings("// SAFETY: one lock.\r\n\(type)").count == 0)
            #expect(Self.findings("  // SAFETY: one lock.\n\t// Second line.\n@frozen\n\(type)").count == 0)
            #expect(Self.findings("// SAFETY: one lock.\n\n\(type)").count == 1)
            #expect(Self.findings("// One lock.\n\(type)").count == 1)
            #expect(Self.findings("\(type)\n// SAFETY: one lock.").count == 1)
        }
    }
#endif
