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
        #expect(index.valueGenerics == ["Bitset.Static", "Static"])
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
            "public struct `Story` { public struct Inner {} }",
            "public protocol `Drawable` {}"
        )
        #expect(index.roots.contains("Drawable"))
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
    func `an extension of a nested type conforms it under its name and its qualified name`() {
        let index = Lint.Source.Index.of("extension Effect.Exit: Handled {}")
        #expect(index.conformances == ["Effect.Exit": ["Handled"], "Exit": ["Handled"]])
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
    func `documents and nested package folders survive a merge`() {
        var index = Lint.Source.Index(documents: ["README.md"], packages: ["example-app"])
        index.merge(Lint.Source.Index(documents: ["NOTES.md"], packages: ["example-server"]))
        #expect(index.documents == ["README.md", "NOTES.md"])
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
        #expect(!imports[1].isGuarded(by: ["Parser"]))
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
        #expect(imports.allSatisfy { !$0.isGuarded(by: ["Parser", "Coder"]) })
    }

    @Test
    func `canImport names a module, not a trait`() {
        let index = Lint.Source.Index.collect(
            from: Parser.parse(source: "#if canImport(Parser)\nimport Parser\n#endif"),
            path: "Sources/Owner/exports.swift"
        )
        #expect(index.imports(under: "Sources")[0].import.isGuarded(by: ["Parser"]) == false)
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
        #expect(imports[0].isGuarded(by: ["Parser"]))
        #expect(!imports[1].isGuarded(by: ["Parser"]))
        #expect(imports[1].isGuarded(by: names))
    }

    @Test
    func `a negated term takes no guard from the rest of a conjunction, and a disjunction with one guards nothing`() {
        let conditions = ["Parser && !os(Windows)", "!DEBUG && Parser", "Parser && !Coder", "!(Parser && Coder)", "Parser || !Coder"]
        let source = conditions.map { "#if \($0)\nimport Map\n#endif" }.joined(separator: "\n")
        let imports = Lint.Source.Index.collect(from: Parser.parse(source: source), path: "Package.swift").imports(under: "").map(\.import)
        #expect(imports.map { $0.isGuarded(by: ["Parser"]) } == [true, true, true, false, false])
        #expect(!imports[2].isGuarded(by: ["Coder"]))
    }
}

extension `Lint.Source.Index Tests`.Test.`Edge Case` {
    @Test
    func `a condition guards by its structure, however its terms are grouped`() {
        let conditions = [
            "Event && Blocking && (Completion || !os(Windows))",
            "(Event && os(Linux)) || (Event && !DEBUG)",
            "Event && Completion || Blocking",
            "Completion || os(Linux)",
        ]
        let source = conditions.map { "#if \($0)\nimport Map\n#endif" }.joined(separator: "\n")
        let imports = Lint.Source.Index.collect(from: Parser.parse(source: source), path: "Package.swift").imports(under: "").map(\.import)
        #expect(imports.map { $0.isGuarded(by: ["Event"]) } == [true, true, false, false])
        #expect(imports[2].isGuarded(by: ["Event", "Blocking"]))
    }

    @Test
    func `an elseif branch is guarded by its own condition`() {
        let index = Lint.Source.Index.collect(
            from: Parser.parse(source: "#if os(Linux)\n#elseif Parser\nimport Map\n#endif"),
            path: "Package.swift"
        )
        #expect(index.imports(under: "")[0].import.isGuarded(by: ["Parser"]))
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
            clauses: [.init(alternatives: [["Trait", "Other"]])],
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

extension `Lint.Source.Index Tests`.Test.`Edge Case` {
    private static func type(_ source: Swift::String) throws -> TypeSyntax {
        try #require(Parser.parse(source: "let a: \(source)").statements.first?.item.as(VariableDeclSyntax.self)?.bindings.first?.typeAnnotation?.type)
    }

    @Test(arguments: [
        ("Int", false), ("() -> Void", true), ("(() -> Void)?", true), ("@Sendable () -> Void", true), ("[() -> Void]", true),
        ("(Int, () -> Void)", true), ("(Int, Int)", false), ("any Service", true), ("some Service", false), ("[any Service]?", true),
    ])
    func `a type does work when a function or an existential is in it`(source: Swift::String, works: Swift::Bool) throws {
        #expect(Lint.Source.Index.Environment.isWork(try Self.type(source)) == works)
    }

    @Test(arguments: [
        ("Story.Stage", "Story.Stage"), ("Story.Stage?", "Story.Stage"), ("[Stage]", "Stage"), ("[Stage?]", "Stage"),
        ("@MainActor Stage", "Stage"), ("[Key: Value]", "[Key: Value]"),
    ])
    func `a type holds the name inside its optional, its array and its attribute`(source: Swift::String, name: Swift::String) throws {
        #expect(Lint.Source.Index.Environment.held(try Self.type(source)) == name)
    }

    @Test(arguments: [
        ("func a() {}", false), ("func a() async {}", true), ("func a() throws {}", true), ("func a() throws(Failure) {}", true),
        ("func a<E: Error>() throws(E) {}", false),
    ])
    func `a function does work when it waits or fails by itself`(source: Swift::String, works: Swift::Bool) throws {
        let function = try #require(`Lint.Source.Index Tests`.Test.Unit.member(source).as(FunctionDeclSyntax.self))
        #expect(Lint.Source.Index.Environment.isWork(function) == works)
    }

    @Test(
        arguments: [
            ("@Dependency(\\.stage) var a", ["stage"]), ("@Dependency(\\Values.`stage`) var a", ["stage"]),
            ("@Story.Dependency(Clock.self) var a", ["*"]), ("@Dependency var a", []), ("@State(\\.stage) var a", []),
        ] as [(Swift::String, Swift::Set<Swift::String>)]
    )
    func `a read of the environment is named by its key path`(source: Swift::String, reads: Swift::Set<Swift::String>) {
        #expect(Lint.Source.Index.of(source).environment.reads == reads)
    }

    @Test
    func `only a stored instance property is held`() {
        let index = Lint.Source.Index.of(
            "struct A { static let one: One; let two: Two; var three: Three { .init() }; let four = 4; let (five, six): (Five, Six); func a() { let seven: Seven } }",
            "struct B { static func work() async {} }"
        )
        #expect(index.environment.holds == ["A": ["Two"]])
        #expect(index.environment.working.isEmpty)
    }

    @Test
    func `a member of no named declaration has no signature`() {
        #expect(Lint.Source.Index.signatures(of: `Lint.Source.Index Tests`.Test.Unit.member("typealias A = B")).isEmpty)
        #expect(Lint.Source.Index.signatures(of: `Lint.Source.Index Tests`.Test.Unit.member("var `a` = 1")) == ["a"])
        #expect(Lint.Source.Index.signatures(of: `Lint.Source.Index Tests`.Test.Unit.member("#if A\n#endif")).isEmpty)
    }

    @Test
    func `a parameter of a subscript has a label only where two names are written`() throws {
        let tree = Parser.parse(source: "struct A { subscript(index: Int, at range: Int) -> Int { 0 } }")
        let member = try #require(tree.statements.first?.item.as(StructDeclSyntax.self)?.memberBlock.members.first?.decl)
        #expect(Lint.Source.Index.signatures(of: member) == ["subscript(_:at:)"])
    }

    @Test
    func `an override is recorded beside members that take no modifier`() {
        let index = Lint.Source.Index.of("class A: B {\n#sourceLocation(file: \"a.swift\", line: 1)\noverride func run() {}\nfunc other() {}\n}")
        #expect(index.overrides == ["A": ["run()"]])
    }

    @Test
    func `a value of the environment that does work is recorded as any`() {
        let index = Lint.Source.Index.of("extension DependencyValues { var run: () -> Void { get { {} } } }")
        #expect(index.environment.values == ["run": ["any"]])
    }

    @Test
    func `a merge keeps the generic parameters it knows`() {
        var index = Lint.Source.Index(generics: ["Box": ["A"]])
        index.merge(Lint.Source.Index(generics: ["Box": ["B"]]))
        #expect(index.generics == ["Box": ["A"]])
    }

    @Test
    func `classes and protocols that inherit in a ring are each read once`() {
        let index = Lint.Source.Index.of("class A: B {}; class B: A {}; protocol P: Q {}; protocol Q: P {}")
        #expect(!index.inherits("A", from: "C"))
        #expect(index.inherits("A", from: "B"))
        #expect(index.protocols(reachableFrom: "P") == ["P", "Q"])
    }

    @Test
    func `a superclass is looked up from the innermost scope outwards`() {
        let index = Lint.Source.Index.of(
            "class Base {}; enum Outer { class Base {}; class Leaf: Base {}; class Far: Elsewhere {} }; enum Other { class Leaf: Base {} }"
        )
        #expect(index.inherits("Outer.Leaf", from: "Outer.Base"))
        #expect(!index.inherits("Outer.Leaf", from: "Base"))
        #expect(index.inherits("Other.Leaf", from: "Base"))
        #expect(!index.inherits("Outer.Far", from: "Elsewhere"))
        #expect(!index.inherits("Unknown", from: "Base"))
    }

    @Test
    func `the requirements of a protocol are its properties, functions and subscripts`() {
        let index = Lint.Source.Index.of(
            "protocol P { associatedtype A; var one: Int { get }; func two(); subscript(i: Int) -> Int { get }; init() }"
        )
        #expect(index.requirements["P"] == ["one", "two", "subscript"])
        #expect(index.associatedTypes["P"] == ["A"])
    }

    @Test
    func `a declaration in a body or a closure has no owner, one in a type or its extension has`() {
        func owners(_ source: Swift::String) -> [Swift::String?] {
            let tree = Parser.parse(source: source)
            return tree.tokens(viewMode: .sourceAccurate).filter { $0.text == "marker" }.map { Lint.Source.Index.owner(of: Syntax($0)) }
        }
        #expect(owners("struct A { let marker = 1 }") == ["A"])
        #expect(owners("extension A.B { struct C { let marker = 1 } }") == ["A.B.C"])
        #expect(owners("protocol A { var marker: Int { get } }") == ["A"])
        #expect(owners("struct A { func a() { let marker = 1 } }") == [nil])
        #expect(owners("struct A { let a = { let marker = 1 } }") == [nil])
        #expect(owners("struct A { var a: Int { let marker = 1 } }") == [nil])
        #expect(owners("func a() { struct A { let marker = 1 } }") == ["A"])
        #expect(owners("let marker = 1") == [nil])
    }

    @Test
    func `an import in a prefix other than a negation is still a guard by its names`() {
        let index = Lint.Source.Index.collect(from: Parser.parse(source: "#if ~Parser\nimport Map\n#endif"), path: "Package.swift")
        #expect(index.imports(under: "").first?.import.clauses.map(\.identifiers) == [["Parser"]])
    }

    @Test
    func `a merge keeps the first manifest and repository, and fills in the ones that are missing`() {
        let first = Lint.Place.Repository("first", kind: "atom")
        let second = Lint.Place.Repository("second", kind: "atom")
        var index = Lint.Source.Index(manifest: "one", repository: first)
        index.merge(Lint.Source.Index(manifest: "two", repository: second))
        #expect(index.manifest == "one")
        #expect(index.repository == first)
        var empty = Lint.Source.Index()
        empty.merge(index)
        #expect(empty.manifest == "one")
        #expect(empty.repository == first)
    }
}

extension `Lint.Source.Index Tests`.Test.Unit {
    @Test
    func `a name is reached through helpers in other files`() {
        let index = Lint.Source.Index.of(
            "extension Signer { func sign(_ key: [UInt8]) { Limbs(key).held() } }",
            "struct Limbs { init(_ bytes: [UInt8]) { self.init(marked: Primitive.secret(bytes)) } }",
            "enum Primitive { static func secret(_ bytes: [UInt8]) -> [UInt8] { CPU.Secret.mark(bytes) } }"
        )
        #expect(index.reaches("Secret.mark", from: ["sign"]))
        #expect(index.reaches("Secret.mark", from: ["Limbs"]))
        #expect(!index.reaches("Secret.mark", from: ["held"]))
    }

    @Test
    func `a computed property is a way to a name`() {
        let index = Lint.Source.Index.of("extension Limbs { var marked: Self { Self(CPU.Secret.mark(value)) } }")
        #expect(index.reaches("Secret.mark", from: ["marked"]))
    }
}

extension `Lint.Source.Index Tests`.Test.`Edge Case` {
    @Test
    func `a parameter or a base that shares the name of a function leads nowhere`() {
        let index = Lint.Source.Index.of(
            "func key() { CPU.Secret.mark(value) }",
            "struct Client { init(key: String) { self.value = key } }",
            "func open() { other.mark(key.count) }"
        )
        #expect(!index.reaches("Secret.mark", from: ["Client"]))
        #expect(!index.reaches("Secret.mark", from: ["open"]))
    }
}
