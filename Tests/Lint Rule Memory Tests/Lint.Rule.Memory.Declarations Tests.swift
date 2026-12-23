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
        ])
        func `every kind of declaration that marks unchecked Sendable unsafe is flagged`(source: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`unchecked sendable categorization`, in: source) == count)
        }

        @Test(arguments: [
            ("struct Value: ~Swift.Copyable, @unchecked Sendable { private let a: Int }", 1),
            ("struct Value: ~Copyable, @unchecked Sendable { let a: Swift.OpaquePointer }", 0),
        ])
        func `an unchecked noncopyable struct is flagged unless it stores a pointer`(source: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`unchecked sendable noncopyable`, in: source) == count)
        }

        @Test(arguments: [
            ("struct Failure<T: ~Swift.Copyable>: ~Copyable {}\nextension Failure: Error {}", 1),
            ("struct Failure<T: ~Swift.Copyable>: ~Copyable {}\nextension Failure: Error where T: Copyable {}", 0),
            ("struct Failure<T: ~Swift::Copyable>: ~Copyable {}\nextension Failure: Error where T: Copyable {}", 0),
        ])
        func `a noncopyable error is flagged unless its conformance makes it copyable`(source: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`noncopyable error`, in: source) == count)
        }

        @Test
        func `a class named through its enclosing type is a class member`() {
            let source = "final class Storage {}\nstruct Value: @unchecked Sendable { let a: Outer.Storage }"
            #expect(Self.count(.`sendable struct with class member`, in: source) == 1)
        }

        @Test(arguments: [
            ("static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool { lhs.a && rhs.b }", 1),
            ("static func < (lhs: borrowing Other, rhs: borrowing Other) -> Bool { lhs.a && rhs.b }", 0),
        ])
        func `a short circuit is flagged over borrowing Self alone`(function: Swift::String, count: Swift::Int) {
            #expect(Self.count(.`borrowing self short circuit`, in: "struct Value { \(function) }") == count)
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
            ("subscript(key: borrowing Element) -> Int { 0 }", 1),
            ("consuming func map<Other>(_ other: consuming Other, _ element: borrowing Element) {}", 1),
            ("func take(_ element: consuming Element, rest: each Element) {}", 0),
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
