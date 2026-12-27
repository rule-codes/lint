import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Memory

    @Suite struct `Lint.Rule.Memory.Declarations Tests` {

        private static func count(_ rule: Lint.Rule, in source: Swift::String, file: Lint.Source.Name = "Sources/Test/Test.swift") -> Swift::Int {
            rule.observe(Lint.Source.parsed(from: source, file: file), .warning).findings.count
        }

        @Test(arguments: [
            ("struct Value: @unsafe @unchecked Sendable {}", 1),
            ("final class Value: @unsafe @unchecked Sendable {}", 1),
            ("enum Value: @unsafe @unchecked Sendable {}", 1),
            ("actor Value: @unsafe @unchecked Sendable {}", 1),
            ("extension Value: @unsafe @unchecked Sendable {}", 1),
            ("enum Value: @unchecked Sendable {}", 0),
            ("struct Value {}", 0),
            ("struct Value: Equatable, @unsafe @unchecked Sendable {}", 1),
            ("struct Value: @unsafe Sendable {}", 0),
            ("struct Value: @unsafe @unchecked Error {}", 0),
        ])
        func `every kind of declaration that marks unchecked Sendable unsafe is flagged`(source: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`unchecked sendable categorization`, in: source) == count)
        }

        @Test(arguments: [
            ("struct Value: ~Swift.Copyable, @unchecked Sendable { private let a: Int }", 1),
            ("struct Value: ~Copyable, @unchecked Sendable { let a: Swift.OpaquePointer }", 0),
            ("struct Value: ~Swift::Copyable, @unchecked Swift.Sendable { let a: Int }", 1),
            ("struct Value: ~Copyable, @unchecked Sendable { func a(_ pointer: OpaquePointer) {} }", 1),
            ("struct Value: ~Copyable, @unchecked Sendable { let a = 0 }", 1),
            ("struct Value: ~Copyable, @unchecked Sendable { class var a: OpaquePointer = b }", 1),
            ("struct Value: ~Copyable, @unchecked Sendable { let a: @MainActor () -> Void }", 0),
            ("struct Value: ~Copyable, @unchecked Sendable { let a: @MainActor @Sendable () -> Void }", 1),
            ("struct Value: ~Copyable, @unchecked Error {}", 0),
            ("struct Value: ~Copyable, @preconcurrency Sendable {}", 0),
            ("struct Value: ~Escapable, @unchecked Sendable {}", 0),
            ("struct Value: @unchecked Sendable {}", 0),
            ("struct Value {}", 0),
        ])
        func `an unchecked noncopyable struct is flagged unless it stores a pointer`(source: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`unchecked sendable noncopyable`, in: source) == count)
        }

        @Test(arguments: [
            ("struct Failure<T: ~Swift.Copyable>: ~Copyable {}\nextension Failure: Error {}", 1),
            ("struct Failure<T: ~Swift.Copyable>: ~Copyable {}\nextension Failure: Error where T: Copyable {}", 0),
            ("struct Failure<T: ~Swift::Copyable>: ~Copyable {}\nextension Failure: Error where T: Copyable {}", 0),
            ("struct Failure<S, T: ~Copyable>: ~Copyable {}\nextension Failure: Error where T: Copyable {}", 0),
            ("struct Failure<S: Sendable, T: ~Copyable>: ~Copyable {}\nextension Failure: Error where T: Copyable {}", 0),
            ("struct Failure<T: ~Copyable>: ~Copyable {}\nextension Failure: Error where T == Int, T: Copyable {}", 0),
            ("struct Failure: @unchecked Swift.Error, ~Copyable {}\nextension Failure {}", 1),
            ("struct Failure: ~Copyable {}\nextension Failure: Sendable {}", 0),
            ("struct Failure: ~Escapable, Error {}", 0),
        ])
        func `a noncopyable error is flagged unless its conformance makes it copyable`(source: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`noncopyable error`, in: source) == count)
        }

        @Test(arguments: [
            ("let a: Outer.Storage", 1),
            ("let a: Storage, b: Swift.Int, c: Storage", 2),
            ("let a: Thread", 1),
            ("let a: [Storage]", 0),
            ("let a = Storage()", 0),
            ("func a(_ storage: Storage) {}", 0),
            ("var a: Storage { borrow { b } }", 0),
        ])
        func `a stored property is a class member when its written type names a class`(member: Swift::String, count: Swift::Int) {
            let source = "final class Storage {}\nstruct Value: @unchecked Sendable { \(member) }"
            #expect(Self.count(.`sendable struct with class member`, in: source) == count)
        }

        @Test(arguments: [
            (": @unchecked Sendable", 1),
            (": Equatable, @unchecked Sendable", 1),
            (": @preconcurrency Sendable", 0),
            (": @unchecked Error", 0),
            (": @unchecked Other.Sendable", 0),
            ("", 0),
        ])
        func `a class member is flagged where the struct is unchecked Sendable alone`(clause: Swift::String, count: Swift::Int) {
            let source = "final class Storage {}\nstruct Value\(clause) { let a: Storage }"
            #expect(Self.count(.`sendable struct with class member`, in: source) == count)
        }

        @Test(arguments: [
            ("static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool { lhs.a && rhs.b }", 1),
            ("static func < (lhs: borrowing Other, rhs: borrowing Other) -> Bool { lhs.a && rhs.b }", 0),
            ("static func < (lhs: consuming Self, rhs: consuming Self) -> Bool { lhs.a && rhs.b }", 0),
            ("static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool", 0),
            ("static func < (_ a: borrowing Self, _ b: borrowing Self) -> Bool { a.c && d }", 1),
        ])
        func `a short circuit is flagged over borrowing Self alone`(function: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`borrowing self short circuit`, in: "struct Value { \(function) }") == count)
        }

        @Test(arguments: [
            ("lhs.a() && b", 1),
            ("lhs[0] || b", 1),
            ("b && !lhs.a", 1),
            ("lhs.a! && b", 1),
            ("lhs.a?.b && c", 1),
            ("(b, lhs.a) && c", 1),
            ("(b, c) && d", 0),
            ("(b < lhs.a) && c", 1),
            ("(b < c) && d", 0),
            (".a && b", 0),
            ("a(lhs.b) && c", 0),
            ("b && c || lhs.a", 2),
            ("lhs.a + b", 0),
        ])
        func `a short circuit is flagged when an operand starts at the borrowed value`(body: Swift::String, count: Swift::Int) {
            let source = "struct Value { static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool { \(body) } }"
            #expect(Self.count(.`borrowing self short circuit`, in: source) == count)
        }

        @Test
        func `an actor whose unchecked Sendable is conditional returns no sending element`() {
            let source = """
                public actor Box<Element> { public func take() -> sending Element { fatalError() } }
                extension Box: @unchecked Sendable where Element: Sendable {}
                extension [Int] { public func first() -> sending Int { 0 } }
                """
            #expect(Self.count(.`sending return conditional sendable state`, in: source) == 1)
        }

        @Test(arguments: [
            ("Element", 1),
            ("`Element`", 1),
            ("Array<Element>", 1),
            ("Swift.Array<Element>", 1),
            ("Element.Index", 1),
            ("Element!", 1),
            ("[Int: Element]", 1),
            ("[Element: Int]", 1),
            ("(Int, Element)", 1),
            ("(Element) -> Int", 1),
            ("() -> Element", 1),
            ("(@Sendable () -> Element)", 1),
            ("any Sequence<Element>", 1),
            ("Sequence<Element> & Error", 1),
            ("Element.Type", 0),
            ("Other", 0),
        ])
        func `a sending result is flagged when its type holds the gated element`(result: Swift::String, count: Swift::Int) {
            let source = """
                public struct Box<Element> { public func take() -> sending \(result) { fatalError() } }
                extension Box: @unchecked Sendable where Element: Sendable {}
                """
            #expect(Self.count(.`sending return conditional sendable state`, in: source) == count)
        }

        @Test(arguments: [
            ("public func take() -> @Sendable () -> Element", 0),
            ("public func take()", 0),
            ("subscript(index: Int) -> sending Element { fatalError() }", 0),
            ("struct Inner {}; public func take() -> sending Element", 1),
            ("class Inner {}; public func take() -> sending Element", 1),
            ("actor Inner {}; public func take() -> sending Element", 1),
            ("struct Inner { public func take() -> sending Element }", 0),
        ])
        func `a member is judged by the type it is written in`(member: Swift::String, count: Swift::Int) {
            let source = """
                extension Other {}
                public struct Box<Element> { \(member) }
                extension Box: @unchecked Sendable where Element: Sendable {}
                """
            #expect(Self.count(.`sending return conditional sendable state`, in: source) == count)
        }

        @Test(arguments: [
            ("extension Outer.Box: Equatable, @unchecked Sendable where Element: Sendable {}", 1),
            ("extension Outer.Box: @unchecked Swift.Sendable where Element: Swift.Sendable {}", 1),
            ("extension Outer.Box: @unchecked Sendable where Other == Int, Element: Sendable {}", 1),
            ("extension Outer.Box: @unchecked Sendable where Element: Equatable {}", 0),
            ("extension Outer.Box: @unchecked Error where Element: Sendable {}", 0),
            ("extension Outer.Box: @preconcurrency Sendable where Element: Sendable {}", 0),
            ("extension Other.Box: @unchecked Sendable where Element: Sendable {}", 0),
        ])
        func `an extension gates the element when it makes the same type unchecked Sendable`(
            conformance: Swift::String,
            count: Swift::Int
        ) {
            let source = "extension Outer.Box { public func take() -> sending Element { fatalError() } }\n\(conformance)"
            #expect(Self.count(.`sending return conditional sendable state`, in: source) == count)
        }

        @Test(arguments: [
            ("Outer<Int>.Inner", 1),
            ("Outer.Inner<Int>", 1),
            ("Outer.Inner", 0),
            ("[Int]", 0),
            ("Swift.Array<Int>", 0),
            ("Box where Element: Sendable", 1),
            ("Box where Element: ~Copyable & ~Escapable", 0),
            ("Box where Element: Sendable & Error", 1),
            ("Box where Element: ~Swift.Copyable", 0),
            ("Box where Element: ~Escapable", 1),
            ("Box where Element: _Trivial", 0),
            ("Box where Element: Other.Copyable", 1),
        ])
        func `an extension of a generic type needs the constraint unless it rules on Copyable`(
            extended: Swift::String,
            count: Swift::Int
        ) {
            let source = "extension \(extended) { consuming func take() {} }"
            #expect(Self.count(.`extension noncopyable constraint`, in: source) == count)
        }

        @Test(arguments: [
            ("subscript(key: borrowing Element) -> Int { 0 }", 1),
            ("consuming func map<Other>(_ other: consuming Other, _ element: borrowing Element) {}", 1),
            ("func take(_ element: consuming Element, rest: each Element) {}", 0),
            ("consuming func map<Other>(_ other: Other, _ element: isolated Element) {}", 0),
            ("consuming func map<Other>(_ other: consuming Array<Int>) {}", 0),
            ("func take(_ element: @escaping () -> Element) {}", 0),
            ("func take<Element>(_ element: consuming Element) {}", 0),
            ("func take<Element>(_ element: consuming Array<Element>) {}", 0),
            ("func take(_ element: consuming Array<Element>) {}", 1),
            ("mutating func take(_ element: Element) {}", 0),
            ("init(_ element: consuming Element) {}", 1),
            ("consuming func map<Other>(_ other: Other) { func take(_ element: consuming Element) {} }", 0),
            ("func map() { func take(_ element: consuming Element) {} }", 1),
            ("class Inner { func take(_ element: consuming Element) {} }", 0),
            ("enum Inner { func take(_ element: consuming Element) {} }", 0),
            ("actor Inner { func take(_ element: consuming Element) {} }", 0),
        ])
        func `an extension needs the constraint when its own members take the element by ownership`(
            member: Swift::String,
            count: Swift::Int
        ) {
            #expect(Self.count(.`extension noncopyable constraint`, in: "extension Box<Element> { \(member) }") == count)
        }
    }
#endif
