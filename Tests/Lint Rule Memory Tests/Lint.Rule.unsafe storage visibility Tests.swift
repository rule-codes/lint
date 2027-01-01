#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Memory

    extension `Lint.Rule Tests` {
        @Suite
        struct `unsafe storage visibility Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`unsafe storage visibility Tests` {
        static func findings(
            in source: Swift::String,
            file: Swift::String = "Sources/X/Test.swift"
        ) -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name(file))
            return Lint.Rule.`unsafe storage visibility`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`unsafe storage visibility Tests`.Unit {
        @Test
        func `public unsafe pointer property is flagged`() {
            let source = """
                struct Buffer {
                    public let storage: UnsafeMutablePointer<UInt8>
                }
                """
            let findings = `Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `private unsafe pointer property is permitted`() {
            let source = """
                struct Buffer {
                    private let storage: UnsafeMutablePointer<UInt8>
                }
                """
            let findings = `Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `internal unsafe pointer property is permitted`() {
            let source = """
                struct Buffer {
                    let storage: UnsafeMutablePointer<UInt8>
                }
                """
            let findings = `Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `public unsafe pointer with unsafe attr is permitted`() {
            let source = """
                struct Buffer {
                    @unsafe public let storage: UnsafeMutablePointer<UInt8>
                }
                """
            let findings = `Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `public non-pointer property is not flagged`() {
            let source = """
                struct Foo {
                    public let count: Int
                }
                """
            let findings = `Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `optional unsafe pointer property still flagged`() {
            let source = """
                struct Buffer {
                    public let storage: UnsafeMutablePointer<UInt8>?
                }
                """
            let findings = `Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `multiple unsafe pointer types in allowlist`() {
            let source = """
                struct Buffer {
                    public let raw: UnsafeRawPointer
                    public let mutableRaw: UnsafeMutableRawPointer
                    public let buf: UnsafeBufferPointer<UInt8>
                }
                """
            let findings = `Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source)
            #expect(findings.count == 3)
        }
    }

    extension `Lint.Rule Tests`.`unsafe storage visibility Tests`.`Edge Case` {
        @Test(arguments: [
            ("open var a: UnsafePointer<Int>", 1), ("package var a: UnsafePointer<Int>", 0), ("public var a = UnsafePointer<Int>(b)", 0),
            ("public var a: UnsafeRawPointer, b: Int, c: UnsafeRawBufferPointer", 2), ("@inlinable public var a: UnsafeMutableRawBufferPointer", 1),
            ("public var a: UnsafeMutableBufferPointer<Int>", 1), ("public var a: UnsafePointers", 0),
        ])
        func `each stored pointer that is public and not marked unsafe is flagged`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`unsafe storage visibility Tests`.findings(in: source).count == count, "\(source)")
        }
    }
#endif
