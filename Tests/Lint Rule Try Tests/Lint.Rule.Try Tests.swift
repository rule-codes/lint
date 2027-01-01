#if Rule
    import Byte
    import Lint
    import Lint_Place
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Try

    enum `Lint.Rule Tests` {}

    extension `Lint.Rule Tests` {
        @Suite
        struct `try optional Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`try optional Tests` {
        static func findings(in source: String, file: String = "test.swift") -> [Diagnostic.Record] {
            let tree = Parser.parse(source: source)
            let converter = SourceLocationConverter(fileName: file, tree: tree)
            var manager = Source.Manager()
            let registered = manager.register(fileID: file, filePath: "\(file)", content: [Byte](utf8: source))
            let parsed = Lint.Source.Parsed(
                file: registered,
                path: Path::Path(stringLiteral: file),
                tree: tree,
                converter: converter
            )
            return Lint.Rule.`try optional`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`try optional Tests`.Unit {
        @Test
        func `try? at top level is flagged`() {
            let source = "let x = try? throwingCall()"
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            let count = findings.count
            #expect(count == 1)
            if count == 1 {
                #expect(findings[0].identifier == "try optional")
                #expect(findings[0].severity == .warning)
            }
        }

        @Test
        func `try? inside function body is flagged`() {
            let source = """
                func read() {
                    let result = try? parse()
                    _ = result
                }
                """
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `multiple try? sites are all flagged`() {
            let source = """
                let a = try? f()
                let b = try? g()
                let c = try? h()
                """
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            #expect(findings.count == 3)
        }

        @Test
        func `try? as a discarded expression is flagged`() {
            let source = "_ = try? cleanup()"
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `nested try? inside method chain is flagged`() {
            let source = "let x = (try? loader.load())?.result"
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `custom severity is honored`() {
            let source = "let x = try? f()"
            let tree = Parser.parse(source: source)
            let converter = SourceLocationConverter(fileName: "test.swift", tree: tree)
            var manager = Source.Manager()
            let registered = manager.register(
                fileID: "test.swift",
                filePath: "test.swift",
                content: [Byte](utf8: source)
            )
            let parsed = Lint.Source.Parsed(
                file: registered,
                path: "test.swift",
                tree: tree,
                converter: converter
            )
            let findings = Lint.Rule.`try optional`.observe(parsed, .error).findings
            let count = findings.count
            #expect(count == 1)
            if count == 1 {
                #expect(findings[0].severity == .error)
            }
        }
    }

    extension `Lint.Rule Tests`.`try optional Tests`.`Edge Case` {
        @Test
        func `try without ? or ! is NOT flagged`() {
            let source = """
                do {
                    let x = try f()
                    _ = x
                } catch {
                    _ = error
                }
                """
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `try! is NOT flagged`() {
            let source = "let x = try! f()"
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `empty file produces no findings`() {
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: "")
            #expect(findings.isEmpty)
        }

        @Test
        func `try? in closure body is flagged`() {
            let source = """
                let action = { () -> Int? in
                    return try? f()
                }
                _ = action
                """
            let findings = `Lint.Rule Tests`.`try optional Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`try optional Tests`.`Edge Case` {
        @Test func `try? in the clean-up of a function is NOT flagged`() {
            #expect(`Lint.Rule Tests`.`try optional Tests`.findings(in: "func read() { defer { try? remove() } }").isEmpty)
        }

        @Test(arguments: [
            "let remove = { try? file.remove() }", "func remove() { try? file.remove() }", "struct Row { init() { try? file.remove() } }",
            "struct Row { var one: Int { get { try? file.remove() } } }",
        ])
        func `try? in what a clean-up declares is flagged`(declared: String) {
            #expect(`Lint.Rule Tests`.`try optional Tests`.findings(in: "defer { \(declared) }").count == 1)
        }
    }
#endif
