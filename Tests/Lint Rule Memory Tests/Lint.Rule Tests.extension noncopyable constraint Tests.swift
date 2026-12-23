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
        struct `extension noncopyable constraint Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`extension noncopyable constraint Tests` {
        static func findings(
            in source: Swift::String,
            file: Lint.Source.Name = "Sources/X/Test.swift"
        )
            -> [Diagnostic.Record]
        {
            let parsed = Lint.Source.parsed(from: source, file: file)
            return Lint.Rule.`extension noncopyable constraint`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`extension noncopyable constraint Tests`.Unit {
        @Test
        func `extension with consuming method but no constraint is flagged`() {
            let source = """
                extension Container<Element> {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `extension with consuming method and noncopyable constraint is permitted`() {
            let source = """
                extension Container where Element: ~Copyable {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension with no ownership-affecting members is not flagged`() {
            let source = """
                extension Container<Element> {
                    func describe() -> String { "" }
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension with borrowing method but no constraint is flagged`() {
            let source = """
                extension Container<Element> {
                    borrowing func peek() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `extension with consuming parameter but no constraint is flagged`() {
            let source = """
                extension Pipe<Token> {
                    func push(_ token: consuming Token) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        // swiftlint:disable:next function_name_whitespace
        func
            `extension with where clause containing noncopyable on a different generic param is permitted`()
        {
            let source = """
                extension Pair where Left: ~Copyable {
                    consuming func split() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `where clause whose comment mentions tilde-Copyable but does not suppress it still fires`() {
            let source = """
                extension Container<Element> where T: /* ~Copyable later */ Sendable {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `extension on namespace containing nested type with consuming init is not flagged`() {
            let source = """
                extension Ownership {
                    struct Indirect<Value: ~Copyable>: ~Copyable {
                        init(consuming value: consuming Value) {}
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension on namespace containing nested type with consuming method is not flagged`() {
            let source = """
                extension Ownership {
                    struct Latch<Value: ~Copyable>: ~Copyable {
                        consuming func take() -> Value { fatalError() }
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        // swiftlint:disable:next function_name_whitespace
        func
            `extension on namespace with both nested type and own consuming method flags only the latter`()
        {
            let source = """
                extension Container<Element> {
                    struct Inner<T: ~Copyable>: ~Copyable {
                        init(consuming value: consuming T) {}
                    }
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `method-local generic consuming parameter on a generic extension is not flagged`() {
            let source = """
                extension Pool<Resource> {
                    func consume<T>(_ value: consuming T) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `method-local generic borrowing parameter on a generic extension is not flagged`() {
            let source = """
                extension Pool<Resource> {
                    func inspect<T>(_ value: borrowing T) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `method-local generic init consuming parameter on a generic extension is not flagged`() {
            let source = """
                extension Box<Element> {
                    init<T>(consuming value: consuming T) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension with consuming parameter whose type is not method-local is still flagged`() {
            let source = """
                extension Pool<Resource> {
                    func take<T>(_ resource: consuming Resource) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `consuming-self method with own generic params on a generic extension is not flagged`() {
            let source = """
                extension Pool<Resource> {
                    public consuming func consume<T>(_ type: T.Type) -> T { fatalError() }
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `borrowing-self method with own generic params on a generic extension is not flagged`() {
            let source = """
                extension Pool<Resource> {
                    public borrowing func inspect<T>(_ type: T.Type) -> Bool { false }
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `consuming-self method whose parameter carries a non-generic ownership type still fires`() {
            let source = """
                extension Pool<Resource> {
                    public consuming func replace<T>(_ next: consuming Resource, tag: T) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `consuming-self method without own generic params is still flagged`() {
            let source = """
                extension Container<Element> {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `extension with positive Copyable constraint is exempt per RULE-EXEMPT-1`() {
            let source = """
                extension Container where Element: Copyable {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension requiring a Copyable-implying protocol is exempt`() {
            let source = """
                extension Container where Element: SignedNumeric {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension requiring a Copyable-implying protocol in a composition is exempt`() {
            let source = """
                extension Container where Element: Sendable & Swift.RawRepresentable {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension pinning a parameter with a same-type requirement is exempt`() {
            let source = """
                extension Container where Element == UInt {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension requiring Equatable alone still fires`() {
            let source = """
                extension Container where Element: Equatable {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `extension with composition positive Copyable constraint is exempt per RULE-EXEMPT-1`() {
            let source = """
                extension Container where Element: SomeProtocol & Copyable {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension with Swift-qualified positive Copyable constraint is exempt per RULE-EXEMPT-1`() {
            let source = """
                extension Container where Element: Swift.Copyable {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension on bare non-generic leaf is exempt via syntactic detection`() {
            let source = """
                extension Comparison {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension on qualified non-generic type is exempt via syntactic detection`() {
            let source = """
                extension Affine.Discrete.Vector {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension on directly-Noncopyable type is exempt via syntactic detection`() {
            let source = """
                extension Lint.Source.Parsed {
                    borrowing func visibility(at position: Int) -> Int { 0 }
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension on Ordinal leaf is not flagged regression check`() {
            let source = """
                extension Ordinal {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `extension on explicit-generic-form of bare leaf still fires`() {
            let source = """
                extension Vector<Element> {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `repeat each T pack expansion usage is exempt`() {
            let source = """
                extension Bundle<Element> {
                    func combine<each T>(_ value: consuming Element, _ values: repeat each T) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `bare each T without repeat each T is NOT pack-exempt`() {
            let source = """
                extension Bundle<Element> {
                    func combine<each T>(_ value: consuming Element) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `stdlib allowlist leaf Array is exempt`() {
            let source = """
                extension Array<Element> {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `filename with the where discriminator is exempt`() {
            let source = """
                extension Container<Element> {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(
                in: source,
                file: "Sources/X/Container where Element is Sendable.swift"
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `filename without the where discriminator still fires`() {
            let source = """
                extension Container<Element> {
                    consuming func transfer() {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(
                in: source,
                file: "Sources/X/Container.swift"
            )
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`extension noncopyable constraint Tests`.`Edge Case` {
        @Test
        func `member parameter of opaque noncopyable type on a copyable extension is permitted`() {
            let source = """
                extension Box<Element> {
                    func inspect(_ value: borrowing some ~Copyable) {}
                }
                """
            let findings = `Lint.Rule Tests`.`extension noncopyable constraint Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }
    }
#endif
