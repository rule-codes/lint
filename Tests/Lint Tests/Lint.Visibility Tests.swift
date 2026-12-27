import Lint
import Lint_Place
import SwiftParser
import SwiftSyntax
import Testing

enum `Lint.Visibility Tests` {}

extension `Lint.Visibility Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Visibility Tests`.Test {
    @Suite struct Effective {}
}

extension `Lint.Visibility Tests`.Test.Unit {
    @Test
    func `Comparable orders narrower visibility lower`() {
        #expect(Lint.Visibility.private < .fileprivate)
        #expect(Lint.Visibility.fileprivate < .internal)
        #expect(Lint.Visibility.internal < .package)
        #expect(Lint.Visibility.package < .public)
        #expect(Lint.Visibility.allCases.allSatisfy { !($0 < $0) })
    }

    @Test
    func `min over chain yields narrowest`() {
        let chain: [Lint.Visibility] = [.public, .package, .fileprivate, .internal]
        let narrowest = chain.min()
        #expect(narrowest == .fileprivate)
    }

    @Test
    func `Raw value identifies cases stably`() {
        #expect(Lint.Visibility.public.rawValue == "public")
        #expect(Lint.Visibility.package.rawValue == "package")
        #expect(Lint.Visibility.internal.rawValue == "internal")
        #expect(Lint.Visibility.fileprivate.rawValue == "fileprivate")
        #expect(Lint.Visibility.private.rawValue == "private")
    }

    @Test
    func `the token of a visibility is its keyword`() {
        #expect(Lint.Visibility.allCases.map(\.token) == ["public", "package", "internal", "fileprivate", "private"])
    }
}

extension `Lint.Visibility Tests`.Test.Effective {
    @Test
    func `Bare struct field defaults to internal`() {
        let source = """
            struct Header {
                var field: Int
            }
            """
        let visibility = firstDeclVisibility(in: source, named: "field")
        #expect(visibility == .internal)
    }

    @Test
    func `Public struct public field is public`() {
        let source = """
            public struct Header {
                public var field: Int
            }
            """
        let visibility = firstDeclVisibility(in: source, named: "field")
        #expect(visibility == .public)
    }

    @Test
    func `Fileprivate struct internal-by-default field is fileprivate`() {
        let source = """
            fileprivate struct Header {
                var field: Int
            }
            """
        let visibility = firstDeclVisibility(in: source, named: "field")
        #expect(visibility == .fileprivate)
    }

    @Test
    func `Private struct public-marked field is private (minimum wins)`() {
        let source = """
            private struct Header {
                public var field: Int
            }
            """
        let visibility = firstDeclVisibility(in: source, named: "field")
        #expect(visibility == .private)
    }

    @Test
    func `Open class collapses to public`() {
        let source = """
            open class Widget {
                open var field: Int = 0
            }
            """
        let visibility = firstDeclVisibility(in: source, named: "field")
        #expect(visibility == .public)
    }

    @Test
    func `Package declaration remains package visible`() {
        let source = "package func helper() {}"
        let visibility = firstDeclVisibility(in: source, named: "helper")
        #expect(visibility == .package)
    }

    @Test
    func `Extension fileprivate covers contained func`() {
        let source = """
            struct Header {}
            fileprivate extension Header {
                func helper() {}
            }
            """
        let visibility = firstDeclVisibility(in: source, named: "helper")
        #expect(visibility == .fileprivate)
    }

    @Test
    func `Nested public struct inside private struct is private`() {
        let source = """
            private struct Outer {
                public struct Inner {
                    public var field: Int = 0
                }
            }
            """
        let visibility = firstDeclVisibility(in: source, named: "field")
        #expect(visibility == .private)
    }

    @Test
    func `Top-level fileprivate function is fileprivate`() {
        let source = """
            fileprivate func helper() {}
            """
        let visibility = firstDeclVisibility(in: source, named: "helper")
        #expect(visibility == .fileprivate)
    }
}

private func firstDeclVisibility(
    in source: Swift::String,
    named name: Swift::String
) -> Lint.Visibility? {
    let tree = Parser.parse(source: source)
    return findNamedDecl(in: Syntax(tree), name: name).map { Lint.Visibility.effective(of: $0) }
}

private func findNamedDecl(in node: Syntax, name: Swift::String) -> Syntax? {
    if let function = node.as(FunctionDeclSyntax.self), function.name.text == name {
        return Syntax(function)
    }
    if let variable = node.as(VariableDeclSyntax.self) {
        for binding in variable.bindings {
            if let identifier = binding.pattern.as(IdentifierPatternSyntax.self),
                identifier.identifier.text == name
            {
                return Syntax(variable)
            }
        }
    }
    for child in node.children(viewMode: .sourceAccurate) {
        if let found = findNamedDecl(in: child, name: name) {
            return found
        }
    }
    return nil
}

extension `Lint.Visibility Tests`.Test.Effective {
    @Test
    func `Bare member of a public struct is internal`() {
        let source = """
            public struct Header {
                static var field: Int { 0 }
            }
            """
        #expect(firstDeclVisibility(in: source, named: "field") == .internal)
    }

    @Test
    func `Bare member of a public struct is internal in an extension too`() {
        let source = """
            extension Header {
                static var field: Int { 0 }
            }
            """
        #expect(firstDeclVisibility(in: source, named: "field") == .internal)
    }

    @Test
    func `Bare member of a public extension is public`() {
        let source = """
            public extension Header {
                func field() {}
            }
            """
        #expect(firstDeclVisibility(in: source, named: "field") == .public)
    }

    @Test
    func `Public member of an internal nested type is internal`() {
        let source = """
            public struct Outer {
                struct Inner {
                    public func field() {}
                }
            }
            """
        #expect(firstDeclVisibility(in: source, named: "field") == .internal)
    }

    @Test
    func `Requirement of a public protocol is public`() {
        let source = """
            public protocol Keyed {
                func field()
            }
            """
        #expect(firstDeclVisibility(in: source, named: "field") == .public)
    }
}

extension `Lint.Visibility Tests`.Test.Unit {
    @Test(arguments: [
        ("package struct A { func a() {} }", false, false),
        ("struct A { package func a() {} }", false, true),
        ("extension A { private public func a() {} }", true, true),
        ("public extension A { func a() {} }", true, true),
        ("public extension A { struct B { func a() {} } }", true, true),
        ("package extension A { func a() {} }", false, true),
        ("extension A { func a() {} }", false, false),
        ("func a() {}", false, false),
        ("static func a() {}", false, false),
        ("internal func a() {}", false, false),
        ("static public func a() {}", true, true),
    ])
    func `a declaration has a level by its own modifiers or its extension's`(
        source: Swift.String,
        public: Swift.Bool,
        package: Swift.Bool
    ) throws {
        let function = try #require(findNamedDecl(in: Syntax(Parser.parse(source: source)), name: "a"))
        let modifiers = try #require(function.as(FunctionDeclSyntax.self)).modifiers
        func declared(_ level: Lint.Visibility) -> Swift.Bool {
            Lint.Visibility.isDeclared(minimum: level, in: modifiers, orExtensionAround: function)
        }
        #expect(declared(.public) == `public`)
        #expect(declared(.package) == `package`)
    }
}
