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
        struct `sending return conditional sendable state Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`sending return conditional sendable state Tests` {
        static func findings(
            in source: Swift::String,
            file: Lint.Source.Name = "Sources/X/Test.swift"
        )
            -> [Diagnostic.Record]
        {
            let parsed = Lint.Source.parsed(from: source, file: file)
            return Lint.Rule.`sending return conditional sendable state`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`sending return conditional sendable state Tests`.Unit {
        @Test
        func `sending Base optional return on unchecked-Sendable-conditional-on-Base type is flagged`() {
            let source = """
                public final class State<Base> {
                    public func borrow() -> sending Base? { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "sending return conditional sendable state")
            }
        }

        @Test
        func `sending Base (non-optional) return is flagged`() {
            let source = """
                public final class State<Base> {
                    public func borrow() -> sending Base { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
        }

        @Test
        func `package-scoped member with sending Base return is flagged`() {
            let source = """
                public final class State<Base> {
                    package func consume() -> sending Base? { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
        }

        @Test
        func `member of a public extension with no modifier of its own is flagged`() {
            let source = """
                public final class State<Base> {}
                public extension State {
                    func borrow() -> sending Base? { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
        }

        @Test
        func `gate declared before the member is still resolved`() {
            let source = """
                extension State: @unchecked Sendable where Base: Sendable {}
                public final class State<Base> {
                    public func borrow() -> sending Base? { fatalError() }
                }
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
        }

        @Test
        func `sending array of Base return is flagged`() {
            let source = """
                public final class State<Base> {
                    public func drain() -> sending [Base] { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
        }

        @Test
        func `subscript with sending Base return is flagged`() {
            let source = """
                public final class State<Base> {
                    public subscript(index: Int) -> sending Base { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`sending return conditional sendable state Tests`.`Edge Case` {
        @Test
        func `sending return mentioning an unrelated type is NOT flagged`() {
            let source = """
                public final class State<Base> {
                    public func other() -> sending Int { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `two distinct types are tracked independently`() {
            let source = """
                public final class Good<Base> {
                    public func borrow() -> Base? { fatalError() }
                }
                extension Good: @unchecked Sendable where Base: Sendable {}

                public final class Bad<Base> {
                    public func borrow() -> sending Base? { fatalError() }
                }
                extension Bad: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`sending return conditional sendable state Tests`.`Edge Case` {
        @Test
        func `plain Base optional return (no sending) is NOT flagged`() {
            let source = """
                public final class State<Base> {
                    public func borrow() -> Base? { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `sending Base return with no conditional-Sendable gate is NOT flagged`() {
            let source = """
                public final class State<Base> {
                    public func borrow() -> sending Base? { fatalError() }
                }
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `plain (non-unchecked) conditional Sendable conformance is NOT flagged`() {
            let source = """
                public final class State<Base> {
                    public func borrow() -> sending Base? { fatalError() }
                }
                extension State: Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `internal member is NOT flagged`() {
            let source = """
                public final class State<Base> {
                    func borrow() -> sending Base? { fatalError() }
                }
                extension State: @unchecked Sendable where Base: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `unconditional unchecked Sendable (no where clause) is NOT flagged`() {
            let source = """
                public struct Storage<Base> {
                    public func borrow() -> sending Base? { fatalError() }
                }
                extension Storage: @unchecked Sendable {}
                """
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(
                in: source
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `empty file produces no findings`() {
            let findings = `Lint.Rule Tests`.`sending return conditional sendable state Tests`.findings(in: "")
            #expect(findings.isEmpty)
        }
    }
#endif
