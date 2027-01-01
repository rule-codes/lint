#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Idiom

    extension `Lint.Rule Tests` {
        @Suite
        struct `string utf8 scanning Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`string utf8 scanning Tests` {
        static func findings(in source: String, file: String = "test.swift") -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name(file))
            return Lint.Rule.`string utf8 scanning`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`string utf8 scanning Tests`.Unit {
        @Test
        func `unicodeScalars firstIndex is flagged`() {
            let source = """
                func find(in content: String) -> String.Index? {
                    content.unicodeScalars.firstIndex(of: "\\n")
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "string utf8 scanning")
                #expect(findings[0].severity == .warning)
            }
        }

        @Test
        func `for in unicodeScalars is flagged`() {
            let source = """
                func op(_ content: String) {
                    for scalar in content.unicodeScalars {
                        handle(scalar)
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `multiple unicodeScalars accesses each flagged`() {
            let source = """
                func op(_ a: String, _ b: String) -> Bool {
                    a.unicodeScalars.count == b.unicodeScalars.count
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.count == 2)
        }
    }

    extension `Lint.Rule Tests`.`string utf8 scanning Tests`.`Edge Case` {
        @Test
        func `utf8 access is NOT flagged`() {
            let source = """
                func find(in content: String) -> String.Index? {
                    content.utf8.firstIndex(of: 0x0A)
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `direct character access is NOT flagged`() {
            let source = """
                func op(_ content: String) -> Character? {
                    content.first
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `utf16 access is NOT flagged - rule scopes to unicodeScalars only`() {
            let source = """
                func op(_ content: String) -> String.UTF16View {
                    content.utf16
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `unrelated member named unicodeScalars on non-String is still flagged`() {
            let source = """
                struct Custom {
                    var unicodeScalars: Int { 0 }
                }
                let x = Custom().unicodeScalars
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].message.contains("The code changes"))
                #expect(!findings[0].message.contains("SwiftLint"))
            }
        }

        @Test
        func `file importing Foundation is out of scope - no findings at all`() {
            let source = """
                import Foundation

                func find(in content: String) -> String.Index? {
                    content.unicodeScalars.firstIndex(of: "\\n")
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `file importing FoundationEssentials is out of scope`() {
            let source = """
                import FoundationEssentials

                func find(in content: String) -> String.Index? {
                    content.unicodeScalars.firstIndex(of: "\\n")
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `file with no Foundation import is still in scope`() {
            let source = """
                import SwiftSyntax

                func find(in content: String) -> String.Index? {
                    content.unicodeScalars.firstIndex(of: "\\n")
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`string utf8 scanning Tests`.`Edge Case` {
        @Test
        func `a loop folding by general category is NOT flagged`() {
            let source = """
                func folded(_ text: String) -> String {
                    var result = String.UnicodeScalarView()
                    for scalar in text.unicodeScalars {
                        if scalar.properties.generalCategory == .nonspacingMark { continue }
                        result.append(scalar)
                    }
                    return String(result)
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `a printable predicate over general category is NOT flagged`() {
            let source = """
                func isPrintable(_ text: String) -> Bool {
                    text.unicodeScalars.allSatisfy { scalar in
                        scalar.properties.generalCategory != .control
                            && scalar.properties.generalCategory != .format
                    }
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `a scalar loop that never reads properties is still flagged`() {
            let source = """
                func newlines(_ text: String) -> Int {
                    var count = 0
                    for scalar in text.unicodeScalars where scalar == "\\n" { count += 1 }
                    return count
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `a properties read outside the scalar predicate does not exempt the scan`() {
            let source = """
                func find(_ text: String, _ marker: Unicode.Scalar) -> String.Index? {
                    guard marker.properties.isAlphabetic else { return nil }
                    return text.unicodeScalars.firstIndex(of: marker)
                }
                """
            let findings = `Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`string utf8 scanning Tests`.`Edge Case` {
        @Test(arguments: ["import Foundation.NSString", "import struct Foundation.Data", "import FoundationNetworking", "import FoundationXML", "import A\nimport Foundation"])
        func `each module of Foundation takes the file out of scope`(imports: String) {
            #expect(`Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: "\(imports)\nlet a = text.unicodeScalars.count").isEmpty)
        }

        @Test(arguments: [
            ("text.unicodeScalars.append(x)", 0), ("text.unicodeScalars.insert(x, at: i)", 0), ("text.unicodeScalars.removeAll()", 0),
            ("text.unicodeScalars.reserveCapacity(1)", 0), ("text.unicodeScalars.removeFirst()", 1), ("text.unicodeScalars", 1),
        ])
        func `a write to the view is no scan`(expression: String, count: Int) {
            #expect(`Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: "func f() { _ = \(expression) }").count == count)
        }

        @Test(arguments: [
            ("for s in text.unicodeScalars where s.properties.isEmoji { use(s) }", 0),
            ("for s in other(text.unicodeScalars) { use(s.properties) }", 1),
            ("_ = text.unicodeScalars.map({ $0.properties.name })", 0),
            ("_ = text.unicodeScalars.reduce(0) { a, s in a } next: { $0.properties }", 0),
            ("_ = text.unicodeScalars.reduce(marker.properties)", 1),
            ("_ = text.unicodeScalars.map { properties[$0] }", 1),
            ("_ = f(text.unicodeScalars) { $0.properties }", 1),
        ])
        func `the properties count where the scan itself reads them`(statement: String, count: Int) {
            #expect(`Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: "func f() { \(statement) }").count == count)
        }

        @Test(arguments: [
            ("func f(_ t: String) -> Unicode.Scalar? { t.unicodeScalars.first }", 0),
            ("func f(_ t: String, _ where: (Unicode.Scalar) -> Bool) { _ = t.unicodeScalars.first }", 0),
            ("func f(_ t: String, _ s: Unicode.Scalar) { _ = t.unicodeScalars.first }", 1),
            ("func f(_ t: String, _ g: (Int) -> Bool) -> Int { t.unicodeScalars.count }", 1),
            ("init(_ t: String, _ g: (Unicode.Scalar) -> Bool) { _ = t.unicodeScalars.first }", 0),
            ("subscript(_ g: (Unicode.Scalar) -> Bool) -> Unicode.Scalar { t.unicodeScalars.first }", 1),
            ("func f(_ t: String) -> Int { t.unicodeScalars.filter { $0.value > 0x7F }.count }", 0),
            ("init(_ t: String) { for s in t.unicodeScalars { if s.value < 32 { use(s) } } }", 0),
            ("subscript(t: String) -> Int { t.unicodeScalars.filter { $0.value > 127 }.count }", 0),
            ("var a: Int { t.unicodeScalars.filter { $0.value > 127 }.count }", 0),
            ("var a: Int { get { t.unicodeScalars.filter { $0.value > 127 }.count } }", 0),
            ("deinit { _ = t.unicodeScalars.filter { $0.value > 127 }.count }", 0),
            ("func f(_ t: String) -> Int { t.unicodeScalars.filter { (32...126).contains($0.value) }.count }", 0),
            ("func f(_ t: String) -> Int { t.unicodeScalars.filter { ok.contains($0.value) }.count }", 1),
            ("func f(_ t: String) -> Int { t.unicodeScalars.filter { $0.value > limit }.count }", 1),
            ("func f(_ t: String) -> Int { for s in t.unicodeScalars { use(s.value) }; return 1 + 2 }", 1),
            ("func f(_ t: String) -> Int { for s in t.unicodeScalars { let v = s.value }; return 1 }", 1),
            ("func f(_ t: String) -> Int { value = 1; return t.unicodeScalars.count }", 1),
            ("func f(_ t: String) -> Int { for s in t.unicodeScalars { if s.value - (a + 1) > b { use(s) } }; return 0 }", 0),
            ("let a = t.unicodeScalars.filter { $0.value > 127 }.count", 1),
            ("func f(_ t: String) -> Bool { t.unicodeScalars.count > 3 }", 1),
        ])
        func `a declaration that works in code points may read them`(declaration: String, count: Int) {
            let source = declaration.hasPrefix("func") || declaration.hasPrefix("let") ? declaration : "final class S { \(declaration) }"
            #expect(`Lint.Rule Tests`.`string utf8 scanning Tests`.findings(in: source).count == count)
        }
    }
#endif
