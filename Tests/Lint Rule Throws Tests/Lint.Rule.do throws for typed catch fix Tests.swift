#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Throws

    extension `Lint.Rule Tests` {
        @Suite
        struct `do throws for typed catch fix Tests` {
            static func fixed(_ source: Swift::String) -> Swift::String? {
                throwsDoCatchTypedFixed(Lint.Source.parsed(from: source, file: "Sources/X/Test.swift"))
            }

            static func findings(_ source: Swift::String) -> Swift::Int {
                Lint.Rule.`do throws for typed catch`.observe(
                    Lint.Source.parsed(from: source, file: "Sources/X/Test.swift"),
                    .warning
                ).findings.count
            }

            static func declines(_ source: Swift::String, sourceLocation: Testing.SourceLocation = #_sourceLocation) {
                #expect(findings(source) > 0, "fixture must fire", sourceLocation: sourceLocation)
                #expect(fixed(source) == nil, sourceLocation: sourceLocation)
                #expect(
                    Lint.Rule.`do throws for typed catch`.repair(
                        Lint.Source.parsed(from: source, file: "Sources/X/Test.swift")
                    ) == .unchanged,
                    sourceLocation: sourceLocation
                )
            }
        }
    }

    extension `Lint.Rule Tests`.`do throws for typed catch fix Tests` {
        @Test
        func `the error type of the one function called is written on the do`() {
            let source = """
                func load() throws(Failure) {}

                func run() {
                    do {
                        try load()
                    } catch {
                        print(error)
                    }
                }
                """
            #expect(Self.findings(source) == 1)
            let output = Self.fixed(source)
            #expect(output == source.replacing("do {", with: "do throws(Failure) {"))
            #expect(output.map(Self.findings) == 0)
            #expect(
                Lint.Rule.`do throws for typed catch`.repair(
                    Lint.Source.parsed(from: source, file: "Sources/X/Test.swift")
                )
                    == .edits([
                        .rewrite(
                            path: "Sources/X/Test.swift",
                            contents: source.replacing("do {", with: "do throws(Failure) {")
                        )
                    ])
            )
        }

        @Test
        func `methods of the same type, called bare and on self, state the type`() {
            let source = """
                struct Store {
                    func read() throws(Store.Failure) -> Int { 1 }
                    func write(_ value: Int) throws(Store.Failure) {}
                    func run() {
                        do {
                            let value = try read()
                            try self.write(value)
                        } catch {
                            print(error)
                        }
                    }
                }
                """
            #expect(Self.fixed(source) == source.replacing("do {", with: "do throws(Store.Failure) {"))
        }

        @Test
        func `two functions with two error types leave the do`() {
            Self.declines(
                """
                func a() throws(One) {}
                func b() throws(Two) {}
                func run() {
                    do {
                        try a()
                        try b()
                    } catch {
                        print(error)
                    }
                }
                """
            )
        }

        @Test
        func `a function the file does not declare leaves the do`() {
            Self.declines(
                """
                func run() {
                    do {
                        try elsewhere()
                    } catch {
                        print(error)
                    }
                }
                """
            )
        }

        @Test
        func `a method of another type with the same name leaves the do`() {
            Self.declines(
                """
                struct Other {
                    func load() throws(Failure) {}
                }
                struct Runner {
                    func run() {
                        do {
                            try load()
                        } catch {
                            print(error)
                        }
                    }
                }
                """
            )
        }

        @Test
        func `a call inside the arguments leaves the do`() {
            Self.declines(
                """
                func load(_ value: Int) throws(Failure) {}
                func run() {
                    do {
                        try load(compute())
                    } catch {
                        print(error)
                    }
                }
                """
            )
        }

        @Test
        func `a throw in the body leaves the do`() {
            Self.declines(
                """
                func load() throws(Failure) {}
                func run() {
                    do {
                        try load()
                        throw Other()
                    } catch {
                        print(error)
                    }
                }
                """
            )
        }

        @Test
        func `a catch that tests the error's type leaves the do`() {
            Self.declines(
                """
                func load() throws(Failure) {}
                func run() {
                    do {
                        try load()
                    } catch {
                        if error is Failure { print(error) }
                    }
                }
                """
            )
        }

        @Test
        func `an untyped function of the same name leaves the do`() {
            Self.declines(
                """
                func load() throws(Failure) {}
                func load(_ value: Int) throws {}
                func run() {
                    do {
                        try load()
                    } catch {
                        print(error)
                    }
                }
                """
            )
        }
    }

    extension `Lint.Rule Tests`.`do throws for typed catch fix Tests` {
        @Test(arguments: [
            "func f() throws(E) {}\nfunc g() { do { try await f() } catch { print(error) } }",
            "func f() throws(E) {}\nfunc g() { do { try unsafe f() } catch { print(error) } }",
            "func f() throws(E) {}\nfunc g() { do { let c = { 1 }; try f() } catch { print(error) } }",
            "func f() throws(E) {}\nfunc g() { do { func h() {}; try f() } catch { print(error) } }",
        ])
        func `the error type is written on a do whose one call has a known type`(source: Swift::String) {
            #expect(Self.fixed(source) == source.replacing("{ do {", with: "{ do throws(E) {"))
        }

        @Test func `a function of an extension is found from a do in the same extension`() {
            let source = "extension S { func f() throws(E) {}\nfunc g() { do { try f() } catch { print(error) } } }"
            #expect(Self.fixed(source) == source.replacing("{ do {", with: "{ do throws(E) {"))
        }

        @Test(arguments: [
            "func f() throws(E) {}\nfunc g() { do /* a */ { try f() } catch { print(error) } }",
            "func f() throws(E) {}\nfunc g() { do // a\n{ try f() } catch { print(error) } }",
            "func f() throws(E) {}\nfunc g() { do { try f { 1 } } catch { print(error) } }",
            "func f() throws(E) {}\nfunc g() { do { try s.f() } catch { print(error) } }",
            "func f() throws(E) {}\nfunc g() { do { let c = { try f() }; try f() } catch { print(error) } }",
        ])
        func `a do whose error type is not certain, or that carries a comment, is left alone`(source: Swift::String) {
            Self.declines(source)
        }

        @Test func `a function of another extension is not taken for the one that is called`() {
            Self.declines("extension A { func f() throws(E) {} }\nextension B { func g() { do { try f() } catch { print(error) } } }")
        }

        @Test func `a file that does not parse is left alone`() {
            #expect(Self.fixed("func f() throws(E) {}\nfunc g() { do { try f() } catch { print(error) }") == nil)
        }
    }
#endif
