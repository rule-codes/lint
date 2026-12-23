import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Memory

    extension `Lint.Rule Tests` {
        @Suite
        struct `noncopyable error Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`noncopyable error Tests` {
        static func findings(
            in source: Swift::String,
            file: Lint.Source.Name = "Sources/X/Test.swift"
        )
            -> [Diagnostic.Record]
        {
            let parsed = Lint.Source.parsed(from: source, file: file)
            return Lint.Rule.`noncopyable error`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`noncopyable error Tests`.Unit {
        @Test
        func `Error and noncopyable struct is flagged`() {
            let source = """
                struct MyError: Error, ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Error without noncopyable is permitted`() {
            let source = """
                struct MyError: Error {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `noncopyable without Error is permitted`() {
            let source = """
                struct Token: ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `Error and noncopyable enum is flagged`() {
            let source = """
                enum MyError: Error, ~Copyable {
                    case oops
                }
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Swift Error fully qualified is flagged`() {
            let source = """
                struct MyError: Swift.Error, ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `noncopyable struct with non-Error protocol is permitted`() {
            let source = """
                struct Token: Sendable, ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `noncopyable protocol conforming to Error is flagged`() {
            let source = """
                protocol Failure: Error, ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Error added by a same-file extension is flagged`() {
            let source = """
                struct E: ~Copyable {}
                extension E: Error {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `nested non-stdlib Module dot Error does not false-positive`() {
            let source = """
                struct E: MyModule.Error, ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `noncopyable class conforming to Error is flagged`() {
            let source = """
                final class MyError: Error, ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `qualified suppression spelling dot Copyable is recognized`() {
            let source = """
                struct MyError: Error, ~Swift.Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`noncopyable error Tests`.`Edge Case` {
        @Test
        func `Error conditional on every noncopyable parameter being Error is permitted`() {
            let source = """
                public enum Either<Left: ~Copyable & ~Escapable, Right: ~Copyable & ~Escapable>: ~Copyable, ~Escapable {}
                extension Either: Swift.Error where Left: Swift.Error, Right: Swift.Error {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `Error conditional on module-selected Error and on Copyable is permitted`() {
            let source = """
                public struct Pair<First: ~Copyable, Second: ~Copyable>: ~Copyable {}
                extension Pair: Swift::Error where First: Swift::Error, Second: Swift.Copyable & Sendable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `Error conditional on only one noncopyable parameter is flagged`() {
            let source = """
                enum Either<Left: ~Copyable, Right: ~Copyable>: ~Copyable {}
                extension Either: Error where Left: Error {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `A parameter the Copyable extension leaves noncopyable needs no constraint`() {
            let source = """
                public struct Tagged<Tag: ~Copyable & ~Escapable, Value: ~Copyable & ~Escapable>: ~Copyable, ~Escapable {}
                extension Tagged: Swift.Copyable where Tag: ~Swift.Copyable & ~Escapable, Value: Swift.Copyable & ~Escapable {}
                extension Tagged: Swift.Error where Tag: ~Copyable & ~Escapable, Value: Swift.Error {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `A parameter the Copyable extension constrains is flagged without its own constraint`() {
            let source = """
                struct Tagged<Tag: ~Copyable, Value: ~Copyable>: ~Copyable {}
                extension Tagged: Copyable where Tag: ~Copyable, Value: Copyable {}
                extension Tagged: Error where Tag: ~Copyable, Value: ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Error conditional on an unrelated constraint is flagged`() {
            let source = """
                enum Either<Left: ~Copyable, Right: ~Copyable>: ~Copyable {}
                extension Either: Error where Left: Sendable, Right: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `conditional Error on a noncopyable type without generic parameters is flagged`() {
            let source = """
                struct Token: ~Copyable {}
                extension Token: Error where Self: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `Error in the inheritance clause of a generic noncopyable type is flagged`() {
            let source = """
                struct Box<Value: ~Copyable>: Error, ~Copyable {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`noncopyable error Tests`.`Edge Case` {
        @Test
        func `Error conditional over a parameter pack is permitted`() {
            let source = """
                public struct Coproduct<each Element: ~Copyable>: ~Copyable {}
                extension Coproduct: Swift::Error where repeat each Element: Swift::Error {}
                """
            let findings = `Lint.Rule Tests`.`noncopyable error Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }
    }
#endif
