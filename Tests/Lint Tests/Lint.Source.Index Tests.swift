import Lint_Place
import SwiftParser
import SwiftSyntax
import Testing

@testable import Lint

enum `Lint.Source.Index Tests` {}

extension `Lint.Source.Index Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Lint.Source.Index {
    fileprivate static func of(_ files: Swift::String...) -> Self {
        var index = Self()
        for file in files { index.merge(.collect(from: Parser.parse(source: file))) }
        return index
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `value generic types are known by simple and qualified name across files`() {
        let index = Lint.Source.Index.of(
            "extension Bitset { public struct Static<let wordCount: Int> {} }",
            "extension Bitset.Static { subscript(index: Int) -> Bool { false } }"
        )
        #expect(index.isValueGeneric("Bitset.Static"))
        #expect(index.isValueGeneric("Static"))
        #expect(!index.isValueGeneric("Bitset"))
    }

    @Test
    func `an associated type witnessed through a conformance in another file is found`() {
        let index = Lint.Source.Index.of(
            "public protocol EffectWithHandler { associatedtype HandlerKey }",
            "extension Effect { public struct Exit: Effect.`Protocol`, EffectWithHandler {} }",
            "extension Effect.Exit { public typealias HandlerKey = Handler.Key }"
        )
        #expect(index.witnesses(associatedType: "HandlerKey", on: "Effect.Exit"))
        #expect(!index.witnesses(associatedType: "Other", on: "Effect.Exit"))
    }

    @Test
    func `public and package members are recorded per type across files`() {
        let index = Lint.Source.Index.of(
            "extension Buffer { public struct Ring { public func push() {}; func hidden() {} } }",
            "extension Buffer.Ring { public func pushBack() {}; package var count: Int { 0 } }",
            "public func free() { let local = 0 }"
        )
        #expect(index.members["Buffer.Ring"] == ["push", "pushBack", "count"])
        #expect(index.members.count == 1)
    }

    @Test
    func `top-level nominal types are recorded across files without nested types`() {
        let index = Lint.Source.Index.of(
            "public enum Watercolor {}",
            "extension Watercolor { public struct Plane {} }",
            "public struct `Story` { public struct Inner {} }"
        )
        #expect(index.roots.contains("Watercolor"))
        #expect(index.roots.contains("Story"))
        #expect(!index.roots.contains("Plane"))
        #expect(!index.roots.contains("Inner"))
    }
}

extension `Lint.Source.Index Tests`.Test.`Edge Case` {
    @Test
    func `associated types are inherited through protocol refinement and extension conformances`() {
        let index = Lint.Source.Index.of(
            "public protocol Keyed { associatedtype Key }",
            "public protocol Refined: Keyed {}",
            "public struct Sample {}",
            "extension Sample: @retroactive Refined {}"
        )
        #expect(index.witnesses(associatedType: "Key", on: "Sample"))
    }

    @Test
    func `an actor conforms to Actor, also from an extension in another file`() {
        let index = Lint.Source.Index.of(
            "actor Sampler {}",
            "extension Sampler { func run() {} }",
            "struct Plain {}"
        )
        #expect(index.protocols(reachableFrom: "Sampler").contains("Actor"))
        #expect(!index.protocols(reachableFrom: "Plain").contains("Actor"))
    }

    @Test
    func `a refinement named like its parent keeps its parent under the written name`() {
        let index = Lint.Source.Index.of(
            "extension Fairytale { protocol Place: Story.Painting.Place { var mood: Int { get } } }"
        )
        #expect(index.refinements["Fairytale.Place"] == ["Story.Painting.Place"])
        #expect(index.requirements["Fairytale.Place"] == ["mood"])
        #expect(index.requirements["Place"] == ["mood"])
        #expect(index.conformances["Place"] == ["Place"])
    }

    @Test
    func `a type without conformances witnesses nothing`() {
        let index = Lint.Source.Index.of(
            "public protocol Keyed { associatedtype Key }",
            "public struct Sample {}"
        )
        #expect(!index.witnesses(associatedType: "Key", on: "Sample"))
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `a member that witnesses a protocol requirement is found`() {
        let index = Lint.Source.Index.of(
            "public protocol _OptionalProtocol<Wrapped> { associatedtype Wrapped; var _wrapped: Wrapped? { get } }",
            "extension Optional: _OptionalProtocol { public var _wrapped: Wrapped? { self } }"
        )
        #expect(index.witnesses(requirement: "_wrapped", on: "Optional"))
        #expect(!index.witnesses(requirement: "_backing", on: "Optional"))
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `a read license survives a merge with files that carry none`() {
        var index = Lint.Source.Index(license: .text("Apache License"))
        index.merge(.collect(from: Parser.parse(source: "struct A {}")))
        #expect(index.license == .text("Apache License"))
        var empty = Lint.Source.Index()
        empty.merge(Lint.Source.Index(license: .absent))
        #expect(empty.license == .absent)
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `nested package folders survive a merge`() {
        var index = Lint.Source.Index(packages: ["example-app"])
        index.merge(Lint.Source.Index(packages: ["example-server"]))
        #expect(index.packages == ["example-app", "example-server"])
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `an import records the identifiers of each enclosing if clause`() {
        let index = Lint.Source.Index.collect(
            from: Parser.parse(source: "#if Parser && os(Linux)\n#if Coder\nimport Map\n#endif\n#endif\nimport Span"),
            path: "Sources/Owner/exports.swift"
        )
        let imports = index.imports(under: "Sources/Owner").map(\.import)
        #expect(imports.map(\.module) == ["Map", "Span"])
        #expect(imports[0].clauses.map(\.identifiers) == [["Parser"], ["Coder"]])
        #expect(imports[0].guards(among: ["Parser", "Coder"]) == ["Coder"])
        #expect(!imports[1].isGuarded(by: ["Parser"], among: ["Parser"]))
        #expect(index.imports(under: "Sources/Other").isEmpty)
    }
}

extension `Lint.Source.Index Tests`.Test.`Edge Case` {
    @Test
    func `an else branch or a negated condition guards nothing`() {
        let index = Lint.Source.Index.collect(
            from: Parser.parse(source: "#if Parser\n#else\nimport Map\n#endif\n#if !Coder\nimport Span\n#endif"),
            path: "Sources/Owner/exports.swift"
        )
        let imports = index.imports(under: "").map(\.import)
        #expect(imports.allSatisfy { !$0.isGuarded(by: ["Parser", "Coder"], among: ["Parser", "Coder"]) })
    }

    @Test
    func `canImport names a module, not a trait`() {
        let index = Lint.Source.Index.collect(
            from: Parser.parse(source: "#if canImport(Parser)\nimport Parser\n#endif"),
            path: "Sources/Owner/exports.swift"
        )
        #expect(index.imports(under: "Sources")[0].import.isGuarded(by: ["Parser"], among: ["Parser"]) == false)
    }
}

extension `Lint.Source.Index Tests`.Test.`Edge Case` {
    @Test
    func `a conjunction guards on any one identifier, a disjunction only on all`() {
        let index = Lint.Source.Index.collect(
            from: Parser.parse(source: "#if Parser && Coder\nimport Map\n#endif\n#if Parser || Coder\nimport Span\n#endif"),
            path: "Package.swift"
        )
        let imports = index.imports(under: "").map(\.import)
        let names: Swift::Set<Swift::String> = ["Parser", "Coder"]
        #expect(imports[0].isGuarded(by: ["Parser"], among: names))
        #expect(!imports[1].isGuarded(by: ["Parser"], among: names))
        #expect(imports[1].isGuarded(by: names, among: names))
    }

    @Test
    func `a negated term takes no guard from the rest of a conjunction, and a disjunction with one guards nothing`() {
        let conditions = ["Parser && !os(Windows)", "!DEBUG && Parser", "Parser && !Coder", "!(Parser && Coder)", "Parser || !Coder"]
        let source = conditions.map { "#if \($0)\nimport Map\n#endif" }.joined(separator: "\n")
        let imports = Lint.Source.Index.collect(from: Parser.parse(source: source), path: "Package.swift").imports(under: "").map(\.import)
        let names: Swift::Set<Swift::String> = ["Parser", "Coder"]
        #expect(imports.map { $0.isGuarded(by: ["Parser"], among: names) } == [true, true, true, false, false])
        #expect(!imports[2].isGuarded(by: ["Coder"], among: names))
    }
}

extension `Lint.Source.Index Tests`.Test.`Edge Case` {
    @Test
    func `types sharing a short name keep apart by qualified name and share facts by short name`() {
        let index = Lint.Source.Index.of(
            "extension A { public struct Key: Hashable {} }",
            "extension B { public struct Key: Comparable {} }"
        )
        #expect(index.protocols(of: "A.Key") == ["Hashable"])
        #expect(index.protocols(of: "B.Key") == ["Comparable"])
        #expect(index.protocols(of: "Key") == ["Hashable", "Comparable"])
        #expect(index.protocols(of: "C.Key") == ["Hashable", "Comparable"])
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `a declaration records its kind and generic parameters across a merge`() {
        var index = Lint.Source.Index.collect(from: Parser.parse(source: "final class Box<T, U> { var value: T }"))
        index.merge(
            .collect(from: Parser.parse(source: "enum Outer { struct Inner {} }\nactor Worker {}\nprotocol Service {}"))
        )
        #expect(index.kinds(of: "Box") == [.class])
        #expect(index.generics(of: "Box") == ["T", "U"])
        #expect(index.kinds(of: "Outer.Inner") == [.struct])
        #expect(index.kinds(of: "Outer") == [.enum])
        #expect(index.kinds(of: "Worker") == [.actor])
        #expect(index.kinds(of: "Service") == [.protocol])
        #expect(index.generics(of: "Outer").isEmpty)
        #expect(index.kinds(of: "Missing").isEmpty)
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `a merge joins what two files say of one name`() {
        var index = Lint.Source.Index(
            associatedTypes: ["P": ["A"]],
            requirements: ["P": ["one"]],
            refinements: ["P": ["Q"]],
            imports: ["File.swift": [.init(module: "Alpha", clauses: [], line: 1)]],
            generics: ["Box": []]
        )
        index.merge(
            Lint.Source.Index(
                associatedTypes: ["P": ["B"]],
                requirements: ["P": ["two"]],
                refinements: ["P": ["R"]],
                imports: ["File.swift": [.init(module: "Beta", clauses: [], line: 2)]],
                generics: ["Box": ["Element"]]
            )
        )
        #expect(index.associatedTypes == ["P": ["A", "B"]])
        #expect(index.requirements == ["P": ["one", "two"]])
        #expect(index.refinements == ["P": ["Q", "R"]])
        #expect(index.imports["File.swift"]?.map(\.module) == ["Alpha", "Beta"])
        #expect(index.generics == ["Box": ["Element"]])
    }

    @Test
    func `the siblings of a member are the other public members of its type`() throws {
        let source = "extension Buffer { public func push() {}; public func pop() {} }; public struct Empty { func hidden() {} }"
        let tree = Parser.parse(source: source)
        let index = Lint.Source.Index.collect(from: tree)
        let declarations = tree.statements.compactMap { $0.item.asProtocol((any DeclGroupSyntax).self)?.memberBlock.members.first }
        #expect(declarations.map { index.siblings(of: Syntax($0), named: "push") } == [["pop"], []])
        #expect(index.siblings(of: Syntax(tree), named: "push").isEmpty)
    }

    @Test
    func `a nested actor conforms to Actor under its name and its qualified name`() {
        let index = Lint.Source.Index.of("enum Outer { actor Inner {} }")
        #expect(index.conformances["Outer.Inner"] == ["Actor"])
        #expect(index.conformances["Inner"] == ["Actor"])
    }

    @Test
    func `a conformance to a protocol no file declares witnesses no requirement`() {
        let index = Lint.Source.Index.of("struct Sample: Elsewhere {}")
        #expect(!index.witnesses(requirement: "run", on: "Sample"))
    }

    @Test
    func `the guards of an import are the names of its innermost clause that asks for one`() {
        let guarded = Lint.Source.Index.Import(
            module: "Alpha",
            clauses: [.init(identifiers: ["Trait", "Other"], isConjunction: true)],
            line: 1
        )
        #expect(guarded.guards(among: ["Trait"]) == ["Trait"])
        #expect(guarded.guards(among: ["Unasked"]).isEmpty)
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `the dependency environment's values, its reads and the types that do work are recorded`() {
        let index = Lint.Source.Index.of(
            "extension __Dependency.Values { public var stage: Story.Stage { get { .still } }; var down: Bool { get { false } } }",
            "extension Story { struct Scene { @Dependency(\\.stage) var stage; @Dependency(Clock.self) var clock } }",
            "public struct Generator { let fill: () -> Void }",
            "public struct Database { let worker: Worker?; public func read() async {} }",
            "extension Story.Stage { func drawn<Failure: Error>(_ body: () throws(Failure) -> Void) throws(Failure) {} }"
        )
        #expect(index.environment.values == ["stage": ["Story.Stage"], "down": ["Bool"]])
        #expect(index.environment.reads == ["stage", "*"])
        #expect(index.environment.working == ["Generator", "Database"])
        #expect(index.environment.holds["Database"] == ["Worker"])
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    static func member(_ source: Swift::String) -> DeclSyntax {
        Parser.parse(source: source).statements.compactMap { $0.item.as(DeclSyntax.self) }[0]
    }

    @Test
    func `an override of an indirect subclass in another file overrides the member`() {
        let index = Lint.Source.Index.of(
            "class Base<Value> { func receive(subscription: Int) {} }",
            "class Middle<Value>: Base<Value> {}",
            "extension Outer { final class Leaf: Middle<Int> { override func receive(subscription: Int) {} } }"
        )
        let member = Self.member("func receive(subscription: Int) {}")
        #expect(index.overrides(member, of: "Base"))
        #expect(!index.overrides(Self.member("func receive(_ value: Int) {}"), of: "Base"))
        #expect(!index.overrides(member, of: "Other"))
    }

    @Test
    func `an override under a class of the same name elsewhere does not count`() {
        let index = Lint.Source.Index.of(
            "enum A { class Base { func run() {} } }",
            "enum B { class Base {}; class Leaf: Base { override func run() {} } }"
        )
        #expect(!index.overrides(Self.member("func run() {}"), of: "A.Base"))
        #expect(index.overrides(Self.member("func run() {}"), of: "B.Base"))
    }

    @Test
    func `a generic parameter is one of an enclosing type only`() {
        let index = Lint.Source.Index.of(
            "extension Publishers { struct MapError<Upstream, Failure> {} }",
            "extension Publishers.MapError { struct Inner<Downstream> {} }"
        )
        #expect(index.isGenericParameter("Failure", enclosing: "Publishers.MapError.Inner"))
        #expect(!index.isGenericParameter("Downstream", enclosing: "Publishers.MapError.Inner"))
        #expect(!index.isGenericParameter("Input", enclosing: "Publishers.MapError.Inner"))
        #expect(!index.isGenericParameter("Failure", enclosing: "Publishers.MapError"))
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `a merge joins the generic parameters, superclasses, overrides and held names of one name`() {
        var index = Lint.Source.Index(parameters: ["f": ["T"]], classes: ["C": ["A"]], overrides: ["C": ["one"]])
        index.environment.values = ["key": ["a"]]
        index.environment.holds = ["type": ["x"]]
        var other = Lint.Source.Index(parameters: ["f": ["U"]], classes: ["C": ["B"]], overrides: ["C": ["two"]])
        other.environment.values = ["key": ["b"]]
        other.environment.holds = ["type": ["y"]]
        index.merge(other)
        #expect(index.parameters == ["f": ["T", "U"]])
        #expect(index.classes == ["C": ["A", "B"]])
        #expect(index.overrides == ["C": ["one", "two"]])
        #expect(index.environment.values == ["key": ["a", "b"]])
        #expect(index.environment.holds == ["type": ["x", "y"]])
    }

    @Test
    func `a member is signed by its name, its labels and whether it belongs to the type`() {
        let tree = Parser.parse(
            source: "class C { class func make(from text: String) {}; subscript(_ i: Int, at j: Int) -> Int { 0 }; static var one = 1, two = 2; var three = 3 }"
        )
        let members = tree.statements.first?.item.as(ClassDeclSyntax.self)?.memberBlock.members.map(\.decl) ?? []
        #expect(
            members.map { Lint.Source.Index.signatures(of: $0) } == [
                ["static make(from:)"], ["subscript(_:at:)"], ["static one", "static two"], ["three"],
            ]
        )
    }

    @Test(arguments: [
        ("A", "A"), ("A.B", "B"), ("A.B.C", "C"), (".B", "B"), ("A.B..", "B"), ("...", "..."), (".", "."), ("", ""),
    ])
    func `the leaf of a type is its last name, and a type without a name is its own leaf`(type: Swift::String, leaf: Swift::String) {
        #expect(Lint.Source.Index.leaf(of: type) == leaf)
    }
}
