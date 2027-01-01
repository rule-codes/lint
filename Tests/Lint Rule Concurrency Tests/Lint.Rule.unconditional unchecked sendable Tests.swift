#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import Testing

    @testable import Lint_Rule_Concurrency

    extension `Lint.Rule Tests` {
        @Suite struct `unconditional unchecked sendable Tests` {
            static func findings(_ source: Swift::String, files: [Swift::String: Swift::String] = [:]) -> Swift::Int {
                `Lint.Rule Tests`.findings(Lint.Rule.`unconditional unchecked sendable`, source, files: files)
            }

            @Test func `a stored parameter without a Sendable condition is a finding`() {
                #expect(Self.findings("struct Box<T>: @unchecked Sendable { var value: T }") == 1)
                #expect(Self.findings("final class Iterator<Element>: @unchecked Sendable { var buffer: [Element] }") == 1)
                #expect(Self.findings("struct Box<T> { var value: T }\nextension Box: @unchecked Sendable {}") == 1)
                #expect(Self.findings("enum Slot<Value>: @unchecked Sendable { case filled(Value) }") == 1)
                #expect(Self.findings("struct Pair<A: Sendable, B>: @unchecked Sendable { let a: A; let b: B }") == 1)
            }

            @Test func `a stored package protocol that is not Sendable is a finding`() {
                #expect(Self.findings("protocol View { func render() }\nstruct AnyView: @unchecked Sendable { let base: any View }") == 1)
                #expect(
                    Self.findings("protocol View: Sendable { func render() }\nstruct AnyView: @unchecked Sendable { let base: any View }") == 0
                )
                #expect(
                    Self.findings("protocol View { func render() }\nstruct AnyView: @unchecked Sendable { let base: any View & Sendable }") == 0
                )
                #expect(Self.findings("struct AnyView: @unchecked Sendable { let base: any Unknown }") == 0)
            }

            @Test func `a Sendable condition, an unstored parameter and an unknown type are not`() {
                #expect(Self.findings("struct Box<T: Sendable>: @unchecked Sendable { var value: T }") == 0)
                #expect(Self.findings("struct Box<T>: @unchecked Sendable where T: Sendable { var value: T }") == 0)
                #expect(Self.findings("struct Box<T> { var value: T }\nextension Box: @unchecked Sendable where T: Sendable {}") == 0)
                #expect(Self.findings("struct Tag<T>: @unchecked Sendable { let id: Int }") == 0)
                #expect(Self.findings("struct Box<T>: @unchecked Sendable { var value: T { fatalError() } }") == 0)
                #expect(Self.findings("extension Elsewhere: @unchecked Sendable {}") == 0)
                #expect(Self.findings("struct Box<T>: Sendable { var value: T }") == 0)
            }

            @Test func `the rule's controls hold`() {
                for outcome in Lint.Rule.`unconditional unchecked sendable`.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }
    }

    extension `Lint.Rule Tests`.`unconditional unchecked sendable Tests` {
        static func holes(_ source: Swift::String) -> [Swift::String] {
            let tree = Parser.parse(source: source)
            return `Concurrency Unconditional Unchecked Sendable`(in: tree, index: .collect(from: tree)).findings.map(\.holes)
        }

        @Test func `a stored parameter that need not be Sendable is a hole`() {
            #expect(Self.holes("struct Box<T>: @unchecked Sendable { let value: T }") == ["`T`"])
            #expect(Self.holes("struct Box<T: Sendable>: @unchecked Sendable { let value: T }") == [])
            #expect(Self.holes("struct Box<T>: @unchecked Sendable where T: Sendable { let value: T }") == [])
            #expect(Self.holes("struct Box<T>: @unchecked Sendable where T: Equatable { let value: T }") == ["`T`"])
            #expect(Self.holes("struct Box<T>: @unchecked Sendable where T == Int { let value: T }") == ["`T`"])
            #expect(Self.holes("struct Box<A, B>: @unchecked Sendable { let a: A\nlet b: [B] }") == ["`A`, `B`"])
        }

        @Test func `only what is stored counts`() {
            #expect(Self.holes("struct Box<T>: @unchecked Sendable { static let value: T? = nil }") == [])
            #expect(Self.holes("struct Box<T>: @unchecked Sendable { var value: T { make() } }") == [])
            #expect(Self.holes("struct Box<T>: @unchecked Sendable { var value: T { get { make() } } }") == [])
            #expect(Self.holes("struct Box<T>: @unchecked Sendable { var value: T { didSet { log() } } }") == ["`T`"])
            #expect(Self.holes("struct Box<T>: @unchecked Sendable { func value() -> T { make() } }") == [])
            #expect(Self.holes("enum Box<T>: @unchecked Sendable { case none, some(T) }") == ["`T`"])
            #expect(Self.holes("enum Box<T>: @unchecked Sendable { case none }") == [])
        }

        @Test func `holes come in the order of the file, an extension's too`() {
            let source = "extension A: @unchecked Sendable {}\nfinal class A<T> { let t: T }\nstruct B<U>: @unchecked Sendable { let u: U }"
            #expect(Self.holes(source) == ["`T`", "`U`"])
            #expect(Self.holes("extension A: @unchecked Sendable where T: Sendable {}\nfinal class A<T> { let t: T }") == [])
            #expect(Self.holes("extension Elsewhere: @unchecked Sendable {}") == [])
        }
    }
#endif
