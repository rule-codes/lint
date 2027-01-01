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
        struct `field copies Tests` {}
    }

    extension `Lint.Rule Tests`.`field copies Tests` {
        static func structure(_ names: [String]) -> String {
            let properties = names.map { "let \($0): Int" }.joined(separator: "\n")
            let parameters = names.map { "\($0): Int" }.joined(separator: ", ")
            let stored = names.map { "self.\($0) = \($0)" }.joined(separator: "\n")
            return "struct S {\n\(properties)\ninit(\(parameters)) {\n\(stored)\n}\n}"
        }

        static func findings(in source: String, file: String = "/w/p/Sources/Core/Value.swift") -> [Diagnostic.Record] {
            Lint.Rule.`field copies`.observe(Lint.Source.parsed(from: source, file: Lint.Source.Name(file)), .note).findings
        }

        @Test(arguments: [(4, 0), (5, 1), (9, 1)])
        func `five fields in a row are a finding and four are none`(fields: Int, findings: Int) {
            let names = ["a", "b", "c", "d", "e", "f", "g", "h", "i"].prefix(fields)
            let passed = names.map { "\($0): row.\($0)" }.joined(separator: ", ")
            #expect(Self.findings(in: Self.structure(Swift.Array(names))).count == findings)
            #expect(Self.findings(in: "@Table struct R {}; let value = Value(\(passed))").count == findings)
        }

        @Test
        func `the finding names the first copy, the number of fields and the macro that fits`() throws {
            let initializer = try #require(
                Self.findings(in: Self.structure(["a", "b", "c", "d", "e"])).first
            )
            #expect(initializer.location.line == 8)
            #expect(initializer.message.contains("5 parameters"))
            #expect(initializer.message.contains("@Memberwise"))
            let conversion = try #require(Self.findings(in: "@Table struct R {}; let v = V(z: 1,\na: r.a, b: r.b, c: r.c, d: r.d, e: r.e)").first)
            #expect(conversion.location.line == 2)
            #expect(conversion.message.contains("from `r`"))
            #expect(conversion.message.contains("@Mapped"))
        }

        @Test
        func `a renamed field ends the row`() {
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: r.a, b: r.b, c: r.other, d: r.d, e: r.e, f: r.f)").isEmpty)
            #expect(Self.findings(in: "@Table struct R {}; let v = V(z: r.other, a: r.a, b: r.b, c: r.c, d: r.d, e: r.e)").count == 1)
        }

        @Test
        func `a converted field ends the row`() {
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: r.a, b: .init(r.b), c: C(raw: r.c), d: r.d.rawValue, e: r.e)").isEmpty)
        }

        @Test
        func `a row with a column that the value lacks is none, read or made`() {
            let table = "@Table struct R { let id: Int; let a: Int; let b: Int; let c: Int; let d: Int; let e: Int }\n"
            let passed = "a: r.a, b: r.b, c: r.c, d: r.d, e: r.e"
            #expect(Self.findings(in: table + "extension V { init(_ r: R) { self.init(\(passed)) } }").isEmpty)
            #expect(Self.findings(in: table + "extension R { static func of(_ r: V, id: Int) -> R { R(id: id, \(passed)) } }").isEmpty)
            #expect(Self.findings(in: table + "func f(_ r: V) -> R { .init(id: 1, \(passed)) }\nfunc g(_ r: V) -> R { R(\(passed)) }").isEmpty)
        }

        @Test
        func `a row whose every column the value has is a finding, read or made`() {
            let table = "@Table struct R { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; static let f = 1; var g: Int { a } }\n"
            let passed = "a: r.a, b: r.b, c: r.c, d: r.d, e: r.e"
            #expect(Self.findings(in: table + "extension V { init(_ r: R) { self.init(\(passed)) } }").count == 1)
            #expect(Self.findings(in: table + "extension R { init(_ r: V) { self.init(\(passed)) } }").count == 1)
        }

        @Test
        func `copies from two values are two rows`() {
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: r.a, b: r.b, c: r.c, d: s.d, e: s.e, f: s.f)").isEmpty)
        }

        @Test
        func `parameters passed on, and an initializer of a class, are none`() {
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: a, b: b, c: c, d: d, e: e)").isEmpty)
            #expect(Self.findings(in: "final class S { init() { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }").isEmpty)
        }

        @Test
        func `an initializer that also computes a value is none`() {
            let source = Self.structure(["a", "b", "c", "d", "e"]).replacing("self.e = e", with: "self.e = e; print(a)")
            #expect(Self.findings(in: source).isEmpty)
        }

        @Test(arguments: [
            "public struct S { public let a: Int; public private(set) var b: Int; let c: Int; let d: Int; let e: Int; init",
            "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; var f: [Int] = []; init",
            "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; init?",
            "struct S { let b: Int; let a: Int; let c: Int; let d: Int; let e: Int; init",
        ])
        func `an initializer the macro would write otherwise is none`(head: String) {
            let body = "(a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
            #expect(Self.findings(in: head + body).isEmpty)
        }

        @Test(arguments: [
            "public struct S { public let a, b: Int; public var c: Int = 0; @Default(1) public let d: Int; public let e: Int?; public init",
            "extension N { public struct S { public let a, b: Int; public var c: Int = 0; @Default(1) public let d: Int; public let e: Int?; public init",
        ])
        func `an initializer the macro writes is a finding, its defaults and all`(head: String) {
            let body = "(a: Int, b: Int, c: Int = 0, d: Int = 1, e: Int?) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
            let close = head.hasPrefix("extension") ? " }" : ""
            #expect(Self.findings(in: head + body + close).count == 1)
        }

        @Test(arguments: [
            ("e: any P", "e: some P", 0), ("e: [Int]", "e: Int...", 0), ("e: F", "e: sending F", 0),
            ("e: F", "e: @escaping F", 0), ("e: F", "e: F", 1),
            ("e: (() -> Int)", "e: @escaping (() -> Int)", 1), ("e: (F, F)", "e: @escaping (F, F)", 0),
            ("e: @Sendable () -> Int", "e: @escaping @Sendable () -> Int", 1), ("e: (() -> A.Failure)?", "e: (() -> B<A>.Failure)?", 0),
        ])
        func `a parameter whose type the macro would write otherwise is none`(property: String, parameter: String, findings: Int) {
            let source =
                "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let \(property); init(a: Int, b: Int, c: Int, d: Int, \(parameter)) "
                + "{ self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
            #expect(Self.findings(in: source).count == findings)
        }

        @Test(arguments: [("public ", ".init(font: .times)", 0), ("public ", ".a4", 1), ("", ".init(font: .times)", 1)])
        func `a public default that names a member in a call is none`(access: String, value: String, findings: Int) {
            let source =
                "\(access)struct S { \(access)let a: Int; \(access)let b: Int; \(access)let c: Int; \(access)let d: Int; \(access)let e: E; "
                + "\(access)init(a: Int, b: Int, c: Int, d: Int, e: E = \(value)) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
            #expect(Self.findings(in: source).count == findings)
        }

        @Test
        func `the way back of a row that one value cannot fill is none, and another value's conversion is a finding`() {
            let table = "@Table struct R { let id: Int; let a: Int; let b: Int; let c: Int; let d: Int; let e: Int }\n"
            let read = "extension V { init(_ r: R) { self.init(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) } }\n"
            let made = "init(_ v: V) { self.init(id: v.id, a: v.a, b: v.b, c: v.c, d: v.d, e: v.e) }"
            #expect(Self.findings(in: table + read + "extension R { \(made) }").isEmpty)
            #expect(Self.findings(in: table + read + "extension R { \(made.replacing("_ v: V", with: "_ v: W")) }").count == 1)
        }

        @Test
        func `a copy between two values without a table in the file is none`() {
            #expect(Self.findings(in: "let v = V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e)").isEmpty)
        }

        @Test
        func `assignments from another value are a finding`() {
            #expect(Self.findings(in: "@Table struct R {}; func f() { x.a = y.a; x.b = y.b; x.c = y.c; x.d = y.d; x.e = y.e }").count == 1)
        }

        @Test(arguments: [
            "@Table struct R {}; let u = q { row, excluded in row.a = excluded.a; row.b = excluded.b; row.c = excluded.c; row.d = excluded.d; row.e = excluded.e }",
            "@Selection struct R {}; let s = q { m in Columns(a: m.a, b: m.b, c: m.c, d: m.d, e: m.e) }",
            "@Selection struct R {}; let s = q { m in R.Columns(a: m.a, b: m.b, c: m.c, d: m.d, e: m.e) }",
        ])
        func `the update of an upsert and a selection of columns are none`(source: String) {
            #expect(Self.findings(in: source).isEmpty)
        }

        @Test
        func `a conversion inside a closure is a finding`() {
            #expect(Self.findings(in: "@Table struct R {}; let v = rows.map { r in V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) }").count == 1)
        }

        @Test(arguments: ["Tests/Core Tests/Value Tests.swift", "/w/p/Sources/Core/Generated/Value.swift"])
        func `a test target and generated code are left alone`(file: String) {
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e)", file: file).isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`field copies Tests` {
        static let five = "self.a = a; self.b = b; self.c = c; self.d = d; self.e = e"

        @Test(arguments: [
            ("struct S { let a, b, c, d: Int; fileprivate let e: Int; fileprivate init", 1),
            ("struct S { let a, b, c, d: Int; private let e: Int; init", 0),
            ("struct S { let a, b, c, d: Int; private let e: Int; private init", 1),
            ("public struct S { public let a, b, c, d, e: Int; init", 0),
            ("public struct S { public let a, b, c, d, e: Int; internal init", 0),
            ("public struct S { public let a, b, c, d: Int; package let e: Int; package init", 1),
            ("open struct S { open let a, b, c, d, e: Int; open init", 1),
            ("public extension N { struct S { public let a, b, c, d, e: Int; public init", 1),
            ("extension N { enum M { struct S { let a, b, c, d, e: Int; init", 1),
            ("public extension N { internal struct S { public let a, b, c, d, e: Int; internal init", 1),
            ("package struct S { package let a, b, c, d, e: Int; init", 0),
            ("package struct S { package let a, b, c, d, e: Int; package init", 1),
            ("public extension N { enum M { public struct S { public let a, b, c, d, e: Int; public init", 1),
            ("struct S { nonisolated let a: Int; let b, c, d, e: Int; init", 1),
            ("struct S { let a, b, c, d: Int; public private(set) var e: Int; private init", 1),
            ("struct S { let a, b, c, d, e: Int; let f = 1; init", 1),
            ("struct S { let a, b, c, d, e: Int; static let f: Int = 1; class var g: Int = 1; lazy var h: Int = 1; init", 1),
            ("struct S { let a, b, c, d, e: Int; var f: Int { 1 }; var g: Int { get { 1 } }; init", 1),
            ("struct S { let a, b, c, d: Int; var e: Int { willSet {} didSet {} }; init", 1),
            ("struct S { let a, b, c, d, e: Int; func f() {}; let (g, h) = (1, 2); init", 1),
            ("struct S {\n#if DEBUG\nlet a: Int\n#else\nlet z: Int\n#endif\nlet b, c, d, e: Int; init", 1),
            ("struct S {\n#if DEBUG\n#endif\nlet a, b, c, d, e: Int; init", 1),
            ("struct S { let a, b, c, d, e: Int; @inlinable init", 0),
            ("struct S { let a, b, c, d: Int; var e: Int = 1; init", 0),
            ("struct S { let a, b, c, d: Int; var e: Int?; init", 0),
            ("struct S { let a, b, c, d: Int; let e: Int?; init", 0),
            ("struct S { let a, b, c, d, e: Int; let f: Int; init", 0),
            ("struct S { let `a`, b, c, d, e: Int; init", 1),
            ("actor S { let a, b, c, d, e: Int; init", 0),
            ("struct T { class S { let a, b, c, d, e: Int; init", 0),
            ("init", 0),
        ])
        func `an initializer is found where the macro would write the same one, access and properties read as Swift does`(head: String, count: Int) {
            let open = head.count { $0 == "{" } - head.count { $0 == "}" }
            let source = head + "(a: Int, b: Int, c: Int, d: Int, e: Int) { \(Self.five) }" + Swift.String(repeating: " }", count: open)
            #expect(Self.findings(in: source).count == count, "\(source)")
        }

        @Test(arguments: [
            ("init(a: Int, b: Int, c: Int, d: Int, e: Int) throws", 0), ("init<T>(a: Int, b: Int, c: Int, d: Int, e: Int)", 0),
            ("init(a: Int, b: Int, c: Int, d: Int, e: Int) where A: B", 0), ("init(_ a: Int, b: Int, c: Int, d: Int, e: Int)", 0),
            ("init(z a: Int, b: Int, c: Int, d: Int, e: Int)", 0), ("init(a z: Int, b: Int, c: Int, d: Int, e: Int)", 0),
            ("init(a: Int, b: Int, c: Int, d: Int)", 0), ("init(a: Int, b: Int, c: Int, d: Int, e: Int, f: Int)", 0),
            ("init(a: Int, b: Int, c: Int, d: Int, e: Int = 1)", 1), ("init(`a`: Int, b: Int, c: Int, d: Int, e: Int)", 1),
        ])
        func `the initializer's own signature decides as well`(signature: String, count: Int) {
            #expect(Self.findings(in: "struct S { let a, b, c, d, e: Int; \(signature) { \(Self.five) } }").count == count)
        }

        @Test
        func `a property without a stated type fits a parameter that gives one`() {
            let source = "struct S { var a = 1; let b, c, d, e: Int; init(a: Int = 1, b: Int, c: Int, d: Int, e: Int) { \(Self.five) } }"
            #expect(Self.findings(in: source).count == 1)
        }

        @Test(arguments: [
            ("self.a = a; self.b = b; self.c = c; self.d = d", 0), ("\(five); self.f = g", 0), ("a = a; b = b; c = c; d = d; e = e", 0),
            ("x.a = a; x.b = b; x.c = c; x.d = d; x.e = e", 0), ("self.a += a; self.b = b; self.c = c; self.d = d; self.e = e", 0),
            (".a = a; .b = b; .c = c; .d = d; .e = e", 0),
        ])
        func `a body that does anything but store its parameters is none`(body: String, count: Int) {
            #expect(Self.findings(in: "struct S { let a, b, c, d, e: Int; init(a: Int, b: Int, c: Int, d: Int, e: Int) { \(body) } }").count == count)
        }

        @Test
        func `two rows of one file come in the order of the source`() {
            let row = "a: r.a, b: r.b, c: r.c, d: r.d, e: r.e"
            let source = "@Table struct R {}\nlet v = V(\(row))\nfunc f() { x.a = y.a; x.b = y.b; x.c = y.c; x.d = y.d; x.e = y.e }\nlet w = W(\(row))"
            #expect(Self.findings(in: source).map(\.location.line) == [2, 3, 4])
        }

        @Test
        func `assignments to two values are two rows`() {
            #expect(Self.findings(in: "@Table struct R {}; func f() { x.a = y.a; x.b = y.b; x.c = y.c; z.d = y.d; z.e = y.e; z.f = y.f }").isEmpty)
        }

        @Test(arguments: [
            ("func f(_ r: V) -> R { .init(PASSED) }", 0), ("func f(_ r: V) -> N.R { .init(PASSED) }", 0), ("func f(_ r: V) { .init(PASSED) }", 1),
            ("let v = .init(PASSED)", 1), ("func f(_ r: V) -> R { R.init(PASSED) }", 0), ("func f(_ r: V) -> R { N.R(PASSED) }", 0),
            ("struct R { func f(_ r: V) { Self(PASSED) } }", 0), ("extension N.R { init(_ r: V) { self.init(PASSED) } }", 0),
            ("func f(_ r: V) { self.init(PASSED) }", 1), ("func f(_ r: R) { V(PASSED) }", 0), ("func f(of r: N.R) { V(PASSED) }", 0),
            ("func f(r: R) { V(PASSED) }", 0), ("func f(_ s: R) { V(PASSED) }", 1), ("func f(_ r: R) { func g() { V(PASSED) } }", 0),
            ("func f(_ r: R) { func g(_ r: V) { V(PASSED) } }", 1), ("func f(_ `r`: `R`) { V(PASSED) }", 0), ("func f(_ r: R) { V(id: r.id, PASSED) }", 1),
            ("func f(_ r: R) { V(id: other, PASSED) }", 1), ("func f(_ r: V) -> R { R(id: other, PASSED) }", 0), ("func f(_ r: V) -> R { R(id: g(r), PASSED) }", 1),
        ])
        func `the table a call makes or reads is found in what the call names, returns and stands in`(source: String, count: Int) {
            let table = "@Table struct R { let id: Int; let a: Int; let b: Int; let c: Int; let d: Int; let e: Int }\n"
            let text = source.replacing("PASSED", with: "a: r.a, b: r.b, c: r.c, d: r.d, e: r.e")
            #expect(Self.findings(in: table + text).count == count, "\(text)")
        }

        @Test(arguments: [
            "static let f: Int = 1", "class var f: Int = 1", "lazy var f: Int = 1", "var f: Int { 1 }", "func f() {}", "let (f, g) = (1, 2)",
        ])
        func `a member that is no column is not asked for`(member: String) {
            let table = "@Selection struct R { let a, b, c, d, e: Int; \(member) }\n"
            #expect(Self.findings(in: table + "func f(_ r: R) { V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) }").count == 1)
            let column = "@Selection struct R { let a, b, c, d, e: Int; var f: Int { didSet {} } }\n"
            #expect(Self.findings(in: column + "func f(_ r: R) { V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) }").isEmpty)
        }

        @Test
        func `a row handed to a macro or a subscript makes no table and is a finding`() {
            let table = "@Table struct R { let id: Int; let a: Int }\n"
            for call in ["#V(PASSED)", "v[PASSED]"] {
                let text = call.replacing("PASSED", with: "a: r.a, b: r.b, c: r.c, d: r.d, e: r.e")
                #expect(Self.findings(in: table + "func f(_ r: R) { \(text) }").count == 1)
            }
        }

        @Test
        func `another macro makes no table, and an argument without a label ends the row`() {
            #expect(Self.findings(in: "@Other struct R {}; let v = V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e)").isEmpty)
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: r.a, b: r.b, r.c, c: r.c, d: r.d, e: r.e)").isEmpty)
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: .a, b: .b, c: .c, d: .d, e: .e)").isEmpty)
            #expect(Self.findings(in: "@Table struct R {}; let v = V(a: `r`.`a`, b: `r`.b, c: `r`.c, d: `r`.d, `e`: `r`.e)").count == 1)
        }
    }
#endif
