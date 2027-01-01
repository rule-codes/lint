#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import Testing

    @testable import Lint_Rule_Concurrency

    extension `Lint.Rule Tests` {
        static func findings(
            _ rule: Lint.Rule,
            _ source: Swift::String,
            file: Swift::String = "Sources/Consumer/File.swift",
            files: [Swift::String: Swift::String] = [:]
        ) -> Swift::Int {
            let control = Lint.Rule.Control(
                id: "probe",
                source: source,
                path: Path::Path(stringLiteral: file),
                expectation: .clean,
                files: Dictionary(uniqueKeysWithValues: files.map { (Path::Path(stringLiteral: $0.key), $0.value) })
            )
            let index = control.index(tree: Parser.parse(source: source)) { Parser.parse(source: $0) }
            return rule.observe(
                Lint.Source.parsed(from: source, file: Lint.Source.Name(file), path: Path::Path(stringLiteral: file), index: index),
                .warning
            ).findings.count
        }
    }

    extension `Lint.Rule Tests` {
        @Suite struct `lock value escape Tests` {
            static func findings(_ source: Swift::String, files: [Swift::String: Swift::String] = [:]) -> Swift::Int {
                `Lint.Rule Tests`.findings(Lint.Rule.`lock value escape`, source, files: files)
            }

            static let box = "final class Box { var n = 0 }\n"

            @Test func `returning the protected class is a finding`() {
                #expect(Self.findings(Self.box + "func f(_ lock: borrowing Lock<Box>) -> Box { lock.withLock { $0 } }") == 1)
                #expect(Self.findings(Self.box + "func f(_ lock: borrowing Lock<Box>) -> Box { lock.withLock { s in s } }") == 1)
                #expect(
                    Self.findings(Self.box + "func f(_ lock: borrowing Lock<Box>) -> Box { lock.withLock { s in let x = s; return x } }") == 1
                )
                #expect(Self.findings(Self.box + "let m = Mutex(Box())\nfunc f() -> Box { m.withLockUnchecked { (s) in return s } }") == 1)
                #expect(Self.findings(Self.box + "struct S { let m: Mutex<Box>\n func f() -> Box { self.m.withLock { $0 } } }") == 1)
            }

            @Test func `returning a package protocol that is not Sendable is a finding`() {
                #expect(Self.findings("protocol P { func run() }\nfunc f(_ lock: borrowing Lock<any P>) -> any P { lock.withLock { $0 } }") == 1)
                #expect(
                    Self.findings("protocol P: Sendable { func run() }\nfunc f(_ lock: borrowing Lock<any P>) -> any P { lock.withLock { $0 } }") == 0
                )
                #expect(
                    Self.findings(
                        "protocol P: Q { func run() }\nfunc f(_ lock: borrowing Lock<any P>) -> any P { lock.withLock { $0 } }",
                        files: ["Sources/Consumer/Q.swift": "protocol Q: Sendable { func stop() }"]
                    ) == 0
                )
            }

            @Test func `a class declared in another file is a finding`() {
                let leak = "func f(_ lock: borrowing Lock<Box>) -> Box { lock.withLock { $0 } }"
                #expect(Self.findings(leak, files: ["Sources/Consumer/Box.swift": "final class Box { var n = 0 }"]) == 1)
                #expect(
                    Self.findings(
                        "func f(_ lock: borrowing Lock<Box<Int>>) -> Box<Int> { lock.withLock { $0 } }",
                        files: ["Sources/Consumer/Box.swift": "final class Box<T> { var value: T }"]
                    ) == 1
                )
                #expect(Self.findings(leak, files: ["Sources/Consumer/Box.swift": "struct Box { var n = 0 }"]) == 0)
                #expect(Self.findings(leak, files: ["Sources/Consumer/Box.swift": "final class Box: Sendable { let n = 0 }"]) == 0)
            }

            @Test func `a value read from it, a swap and a Sendable value are not`() {
                #expect(Self.findings(Self.box + "func f(_ lock: borrowing Lock<Box>) -> Int { lock.withLock { $0.n } }") == 0)
                #expect(
                    Self.findings(Self.box + "func f(_ lock: borrowing Lock<Box>) -> Box { lock.withLock { s in let old = s; s = Box(); return old } }") == 0
                )
                #expect(Self.findings("final class Box: Sendable {}\nfunc f(_ lock: borrowing Lock<Box>) -> Box { lock.withLock { $0 } }") == 0)
                #expect(
                    Self.findings(
                        Self.box + "func f(_ lock: borrowing Lock<Box>) -> Box { lock.withLock { $0 } }",
                        files: ["Sources/Consumer/Box+Sendable.swift": "extension Box: @unchecked Sendable {}"]
                    ) == 0
                )
                #expect(Self.findings("func f(_ lock: borrowing Lock<Int>) -> Int { lock.withLock { $0 } }") == 0)
                #expect(Self.findings("func f(_ lock: borrowing Lock<Unknown>) -> Unknown { lock.withLock { $0 } }") == 0)
            }

            @Test func `the rule's controls hold`() {
                for outcome in Lint.Rule.`lock value escape`.outcomes() { #expect(outcome.holds, "\(outcome)") }
            }
        }
    }

    extension `Lint.Rule Tests`.`lock value escape Tests` {
        static func escapes(_ call: Swift::String, lock: Swift::String = "Lock<Box>") -> Swift::Int {
            findings(box + "func f(lock: borrowing \(lock)) -> Box { \(call) }")
        }

        @Test func `the closure may be an argument, and its value may be in parentheses`() {
            #expect(Self.escapes("lock.withLock({ $0 })") == 1)
            #expect(Self.escapes("lock.withLock { ($0) }") == 1)
            #expect(Self.escapes("lock.withLock { (s) in s }") == 1)
            #expect(Self.escapes("lock.withLock { (box s: inout Box) in s }") == 1)
            #expect(Self.escapes("lock.withLock { ($0, 1) }") == 0)
        }

        @Test func `a closure without a parameter, and a lock nobody can name, are not judged`() {
            #expect(Self.escapes("lock.withLock { () in shared }") == 0)
            #expect(Self.escapes("make().withLock { $0 }") == 0)
            #expect(Self.escapes("other.withLock { $0 }") == 0)
            #expect(Self.escapes("lock.withLock(body)") == 0)
        }

        @Test func `only a class of this package that is not Sendable is judged`() {
            #expect(Self.escapes("lock.withLock { $0 }", lock: "Lock<any P & Q>") == 0)
            #expect(Self.escapes("lock.withLock { $0 }", lock: "Lock<[Box]>") == 0)
            #expect(Self.escapes("lock.withLock { $0 }", lock: "Lock<Box<Int>>") == 0)
            #expect(Self.escapes("lock.withLock { $0 }", lock: "Holder<Box>") == 0)
            #expect(Self.escapes("lock.withLock { $0 }", lock: "Lock") == 0)
            #expect(Self.escapes("lock.withLock { $0 }", lock: "Lock<any @retroactive P>") == 0)
        }

        @Test func `a name that takes another value no longer names the protected one`() {
            #expect(Self.escapes("lock.withLock { s in var x = s; x = Box(); return x }") == 0)
            #expect(Self.escapes("lock.withLock { s in var x = s; let x = Box(); return x }") == 0)
            #expect(Self.escapes("lock.withLock { s in let (a, b) = pair; return s }") == 1)
            #expect(Self.escapes("lock.withLock { s in log(); return s }") == 1)
            #expect(Self.escapes("lock.withLock { s in total += 1; return s }") == 1)
        }

        @Test func `the lock is known from what it is made with`() {
            let use = "\nfunc f() -> Box { m.withLock { $0 } }"
            #expect(Self.findings(Self.box + "let m = Synchronization.Mutex(Box())" + use) == 1)
            #expect(Self.findings(Self.box + "let m = Mutex<Box>(start)" + use) == 1)
            #expect(Self.findings(Self.box + "let m = Mutex(start)" + use) == 0)
            #expect(Self.findings(Self.box + "let m = Mutex(Box(), 1)" + use) == 0)
            #expect(Self.findings(Self.box + "let m = make()(Box())" + use) == 0)
            #expect(Self.findings(Self.box + "let m = Holder(Box())" + use) == 0)
            #expect(Self.findings(Self.box + "let (m, n) = (Mutex(Box()), 1)" + use) == 0)
        }

        @Test func `a protocol two others refine is asked once`() {
            let source = "protocol P: Q, R { func run() }\nprotocol Q: S { func q() }\nprotocol R: S { func r() }\nprotocol S { func s() }\n"
            #expect(Self.findings(source + "func f(lock: borrowing Lock<any P>) -> any P { lock.withLock { $0 } }") == 1)
        }
    }
#endif
