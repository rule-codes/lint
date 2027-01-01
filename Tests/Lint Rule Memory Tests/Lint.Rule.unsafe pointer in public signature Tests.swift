#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Memory

    extension `Lint.Rule Tests` {
        @Suite
        struct `unsafe pointer in public signature Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension `Lint.Rule Tests`.`unsafe pointer in public signature Tests` {
        static func findings(_ source: Swift::String, file: Swift::String = "Sources/X/X.swift") -> [Diagnostic.Record] {
            Lint.Rule.`unsafe pointer in public signature`.observe(Lint.Source.parsed(from: source, file: Lint.Source.Name(file)), .warning)
                .findings
        }
    }

    extension `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.Unit {
        @Test
        func `a public function, initializer, subscript, property, alias and case are each flagged`() {
            let findings = `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(
                """
                public struct Buffer {
                    public init(start: UnsafeMutablePointer<UInt8>) {}
                    public func withBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { fatalError() }
                    public subscript(index: Int) -> UnsafePointer<UInt8> { fatalError() }
                    public var base: Swift.UnsafeRawPointer? { nil }
                    public typealias Base = UnsafeRawPointer
                }
                public enum Storage { case pointer(UnsafeRawPointer) }
                """
            )
            #expect(findings.count == 6)
            #expect(findings[0].message.hasPrefix("[unsafe pointer in public signature]:"))
        }

        @Test
        func `the members of a public extension and of a public protocol are public`() {
            let findings = `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(
                """
                public extension Buffer { func bytes() -> UnsafeRawPointer { fatalError() } }
                public protocol Contiguous { func base() -> UnsafeRawPointer }
                """
            )
            #expect(findings.count == 2)
        }

        @Test
        func `a finding stands at the pointer's type, where a fork's signature of its upstream passes`() {
            let source = "public func withBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { fatalError() }"
            let columns = `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(source).map(\.location.column)
            #expect(columns == [35])
        }
    }

    extension `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.`Edge Case` {
        @Test
        func `hidden declarations, bodies and tests are not flagged`() {
            let source = """
                public struct Buffer {
                    func base() -> UnsafeRawPointer { fatalError() }
                    @usableFromInline internal var start: UnsafeRawPointer
                    private let end: UnsafeRawPointer
                    public func sum() -> Int { let p: UnsafeRawPointer? = nil; return p == nil ? 0 : 1 }
                }
                struct Hidden { public func base() -> UnsafeRawPointer { fatalError() } }
                extension Hidden { func other() -> UnsafeRawPointer { fatalError() } }
                """
            #expect(`Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(source).isEmpty)
            #expect(
                `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(
                    "public func f(_ p: UnsafeRawPointer) {}",
                    file: "Tests/X Tests/X Tests.swift"
                ).isEmpty
            )
        }
    }

    extension `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.`Edge Case` {
        @Test
        func `a declaration that states its pointer contract is not flagged`() {
            let source = """
                public enum Kernel {
                    @unsafe public static func read(_ buffer: UnsafeMutableRawPointer) {}
                    @_spi(Syscall) public static func open(_ path: UnsafePointer<CChar>) {}
                }
                @unsafe public struct Segment { public var base: UnsafeMutableRawPointer? }
                extension Swift.UnsafeRawPointer { public func advanced(by size: Size) -> UnsafeRawPointer { self } }
                extension UnsafeMutableBufferPointer<UInt8> { public init(_ other: UnsafeMutableRawBufferPointer) { fatalError() } }
                """
            #expect(`Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(source).isEmpty)
        }

        @Test
        func `a declaration without a stated contract is still flagged`() {
            let source = """
                @available(macOS 26, *) public func read(_ buffer: UnsafeMutableRawPointer) {}
                extension Buffer { @inlinable public func base() -> UnsafeRawPointer { fatalError() } }
                """
            #expect(`Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(source).count == 2)
        }
    }

    extension `Lint.Rule Tests`.`unsafe pointer in public signature Tests`.`Edge Case` {
        @Test(arguments: [
            ("open class A { open func f() -> UnsafeRawPointer { a } }", 1),
            ("public protocol P { associatedtype A; subscript(i: Int) -> UnsafeRawPointer { get } }", 1),
            ("protocol P { func f() -> UnsafeRawPointer }", 0),
            ("public extension A { private func f() -> UnsafeRawPointer { a } }", 0),
            ("private extension A { public func f() -> UnsafeRawPointer { a } }", 1),
            ("public struct A { public struct B { public func f() -> UnsafeRawPointer { a } } }", 1),
            ("public struct A { struct B { public func f() -> UnsafeRawPointer { a } } }", 0),
            ("public func f() { public func g() -> UnsafeRawPointer { a } }", 0),
            ("public struct A { public private(set) var a: UnsafeRawPointer }", 1),
            ("public struct A { package var a: UnsafeRawPointer }", 0),
            ("public struct A { fileprivate var a: UnsafeRawPointer }", 0),
            ("public struct A { public static var a: UnsafeRawPointer }", 1),
            ("public struct A { static public var a: UnsafeRawPointer }", 1),
            ("public var a = UnsafeRawPointer(b)", 0),
            ("public var a: UnsafeRawPointers", 0),
            ("public var a: NotUnsafeRawPointer", 0),
            ("enum A { case a(UnsafeRawPointer) }", 0),
            ("@unsafe public enum A { case a(UnsafeRawPointer) }", 0),
            ("public enum A { case a(Int) }", 0),
            ("public struct A { public init(a: Int) {} }", 0),
            ("extension Unsafe { public func f() -> UnsafeRawPointer { a } }", 1),
            ("extension A.UnsafePointer<Int> { public func f() -> UnsafeRawPointer { a } }", 0),
            ("public let a: () -> Void = { let b: UnsafeRawPointer }", 0),
            ("let a = { public func f() -> UnsafeRawPointer { a } }", 0),
            ("var a: Int { public func f() -> UnsafeRawPointer { a } }", 0),
            ("do { public func f() -> UnsafeRawPointer { a } }", 0),
            ("run { public func f() -> UnsafeRawPointer { a } }", 0),
            ("#if os(Linux)\n@unsafe\n#endif\npublic func f() -> UnsafeRawPointer { a }", 1),
            ("#if os(Linux)\npublic func f() -> UnsafeRawPointer { a }\n#endif", 1),
        ])
        func `a pointer is flagged where a user of the package can reach its signature`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings(source).count == count, "\(source)")
        }

        @Test(arguments: [("Sources/X/X.swift", 1), ("Kit/Sources/X/X.swift", 1), ("X.swift", 0), ("MySources/X.swift", 0)])
        func `only sources are judged`(file: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`unsafe pointer in public signature Tests`.findings("public func f(_ p: UnsafeRawPointer) {}", file: file).count == count, "\(file)")
        }
    }
#endif
