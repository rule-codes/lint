import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Platform

    enum `Lint.Rule Tests` {}

    extension `Lint.Rule Tests` {
        @Suite
        struct `convention c representability Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`convention c representability Tests` {
        static func findings(
            in source: Swift::String,
            file: Lint.Source.Name = "test.swift"
        ) -> [Diagnostic
            .Record]
        {
            let parsed = Lint.Source.parsed(from: source, file: file)
            return Lint.Rule.`convention c representability`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`convention c representability Tests`.Unit {
        @Test
        func `convention c with UnsafeMutablePointer to qualified type is flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutablePointer<Kernel.Signal.Information>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "convention c representability")
                #expect(findings[0].severity == .warning)
            }
        }

        @Test
        func `convention c with UnsafePointer to qualified type is flagged`() {
            let source = """
                let cb: @convention(c) (UnsafePointer<Foo.Bar>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `convention c with UnsafeMutablePointer to bare Swift struct is flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutablePointer<MyStruct>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `multiple unsafe-pointer-to-qualified parameters each flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutablePointer<Foo.Bar>?, UnsafeMutablePointer<Baz.Qux>?) -> Void = { _, _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.count == 2)
        }
    }

    extension `Lint.Rule Tests`.`convention c representability Tests`.`Edge Case` {
        @Test
        func `convention c with OpaquePointer is NOT flagged`() {
            let source = """
                let cb: @convention(c) (OpaquePointer?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `convention c with UnsafeMutableRawPointer is NOT flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutableRawPointer?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `convention c with UnsafeMutablePointer to primitive Int32 is NOT flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutablePointer<Int32>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `convention c with UnsafeMutablePointer to Int32Wrapper (near-miss) is flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutablePointer<Int32Wrapper>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `non-convention-c function type with same pointer is NOT flagged`() {
            let source = """
                let cb: (UnsafeMutablePointer<Foo.Bar>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `convention swift with qualified pointer is NOT flagged`() {
            let source = """
                let cb: @convention(swift) (UnsafeMutablePointer<Foo.Bar>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `convention c with UnsafeMutablePointer to Darwin-qualified C struct is NOT flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutablePointer<Darwin.kevent>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `convention c with UnsafeMutablePointer to Glibc-qualified C struct is NOT flagged`() {
            let source = """
                let cb: @convention(c) (UnsafeMutablePointer<Glibc.stat>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `convention c with cType variant is also matched`() {
            let source = """
                let cb: @convention(c, cType: "void (*)(int *)") (UnsafeMutablePointer<Foo.Bar>?) -> Void = { _ in }
                """
            let findings = `Lint.Rule Tests`.`convention c representability Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`convention c representability Tests`.`Edge Case` {
        @Test(arguments: [
            ("UnsafeMutablePointer<Foo.Bar>!", 1), ("inout UnsafeMutablePointer<Foo.Bar>", 1), ("(Int32, Int32)", 0), ("UnsafePointer", 0),
            ("Int32", 0), ("UnsafePointer<[Int].Index>", 1), ("UnsafePointer<Glibc.a.b>", 0), ("UnsafePointer<stat>", 0),
        ])
        func `a parameter is flagged when it points to a type of Swift`(parameter: Swift::String, count: Swift::Int) {
            let source = "let cb: @Sendable @convention(c) (\(parameter)) -> Void = { _ in }"
            #expect(`Lint.Rule Tests`.`convention c representability Tests`.findings(in: source).count == count)
        }

        @Test
        func `convention c on a name that is no function type is NOT flagged`() {
            #expect(`Lint.Rule Tests`.`convention c representability Tests`.findings(in: "let cb: @convention(c) Handler<UnsafePointer<Foo.Bar>>").isEmpty)
        }
    }
#endif
