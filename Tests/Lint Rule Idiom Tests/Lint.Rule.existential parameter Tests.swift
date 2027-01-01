#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Idiom

    extension `Lint.Rule Tests` {
        @Suite
        struct `existential parameter Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests` {
        static func findings(
            _ source: Swift::String,
            file: Swift::String = "Sources/Fixture/Fixture.swift"
        ) -> [Diagnostic.Record] {
            Lint.Rule.`existential parameter`
                .observe(Lint.Source.parsed(from: source, file: Lint.Source.Name(file)), .warning)
                .findings
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.Unit {
        @Test
        func `existential parameters are flagged`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                func render(_ view: any View, into sink: [any Sink], fallback: (any View)?) {}
                init(source: any Source) {}
                subscript(key: any Hashable) -> Int { 0 }
                """
            )
            #expect(findings.count == 5)
            #expect(findings[0].message.hasPrefix("[existential parameter] [SOURCE-EXISTENTIAL-PARAMETER]:"))
        }

        @Test
        func `generic and opaque parameters are clean`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                "func render<V: View>(_ view: V, other: some View) {}"
            )
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.`Edge Case` {
        @Test
        func `any Error is admitted`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                "func report(_ error: any Error, other: any Swift.Error) {}"
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `closure parameter types are left to the closure`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                "func each(_ body: (any View) -> Void) {}"
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `tests are out of scope`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                "func render(_ view: any View) {}",
                file: "Tests/Fixture Tests/Fixture Tests.swift"
            )
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.Integration {
        @Test
        func `stored existential properties are not parameters`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                "struct Box { let value: any View }",
                file: "/workspace/swift-fixture/Sources/Fixture/Box.swift"
            )
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.`Edge Case` {
        @Test
        func `Codable requirement witnesses are admitted`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                extension Box: Encodable {
                  public func encode(to encoder: any Encoder) throws(any Error) {}
                }
                extension Box: Decodable {
                  public init(from decoder: any Swift.Decoder) throws(any Error) {}
                }
                """
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `Encoder and Decoder outside the Codable witnesses are still flagged`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                func log(_ encoder: any Encoder) {}
                func encode(to sink: any Sink) {}
                func encode(to encoder: any Encoder, options: Int) {}
                init(decoder: any Decoder) {}
                init(from source: any Source) {}
                static func make(from decoder: any Decoder) {}
                """
            )
            #expect(findings.count == 6)
        }

        @Test
        func `witness shapes are flagged without a Codable conformance on the type`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                extension Box {
                  func encode(to encoder: any Encoder) throws {}
                }
                extension Box: Hashable {
                  init(from decoder: any Decoder) throws {}
                }
                extension Box: Encodable {
                  init(from decoder: any Decoder) throws {}
                }
                func encode(to encoder: any Encoder) {}
                """
            )
            #expect(findings.count == 3)
        }

        @Test
        func `nested CodingKeys do not hide the enclosing conformance`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                extension Box: Swift.Codable {
                  private enum CodingKeys: String, CodingKey { case value }
                  public init(from decoder: any Swift.Decoder) throws {}
                  public func encode(to encoder: any Swift.Encoder) throws {}
                }
                """
            )
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.`Edge Case` {
        @Test
        func `a collection of existentials names the heterogeneous alternatives`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                func render(_ view: any View, fallback: (any View)?, into sinks: [any Sink]) {}
                """
            )
            #expect(findings.count == 3)
            #expect(findings[0].message.contains("take `some P`"))
            #expect(findings[1].message.contains("take `some P`"))
            #expect(findings[2].message.contains("parameter pack"))
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.`Edge Case` {
        @Test
        func `Sendable key path existentials are admitted`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                init(_ keyPath: any WritableKeyPath<Root, Bool> & Sendable) {}
                func read(_ keyPath: any Swift.KeyPath<Root, Int> & Swift.Sendable) {}
                func write(_ keyPath: (any ReferenceWritableKeyPath<Root, Int> & Sendable)?) {}
                """
            )
            #expect(findings.isEmpty)
        }

        @Test
        func `key path existentials without Sendable are still flagged`() {
            let findings = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                init(_ keyPath: any WritableKeyPath<Root, Bool>) {}
                func read(_ value: any View & Sendable) {}
                """
            )
            #expect(findings.count == 2)
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.`Edge Case` {
        @Test
        func `a pack pinned to one type is admitted, every other pack is flagged`() {
            let admitted = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                init<each Value>(_ parts: repeat any SQL.Loading<Record, each Value>) {}
                func render<each Value>(_ parts: repeat any Loading<Record, [each Value]>) {}
                """
            )
            #expect(admitted.isEmpty)
            let flagged = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                func a<each Value>(_ parts: repeat any Loading<each Value>) {}
                func b<each Value>(_ parts: repeat (any View, each Value)) {}
                func c(_ part: any Loading<Record, Value>) {}
                func d<each Value>(_ parts: repeat [any Loading<Record, each Value>]) {}
                """
            )
            #expect(flagged.count == 4)
        }

        @Test
        func `the default visit of a markup visitor is a witness`() {
            let witness = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                struct Converter: MarkupVisitor {}
                extension Converter {
                    mutating func defaultVisit(_ markup: any Markup) -> Result { .init() }
                }
                """
            )
            #expect(witness.isEmpty)
            let other = `Lint.Rule Tests`.`existential parameter Tests`.findings(
                """
                struct Converter {}
                extension Converter {
                    mutating func defaultVisit(_ markup: any Markup) -> Result { .init() }
                    func render(_ markup: any Markup) {}
                }
                """
            )
            #expect(other.count == 2)
        }
    }

    extension `Lint.Rule Tests`.`existential parameter Tests`.`Edge Case` {
        @Test(arguments: [
            ("_ a: isolated any Actor", 0), ("_ a: sending any P", 1), ("_ a: (any P)", 1), ("_ a: (any P, Int)", 1), ("_ a: some P", 0),
            ("_ t: any MTLTexture", 0), ("_ t: any NSCopying", 0), ("_ t: any CAction", 1), ("_ t: any CI", 1), ("_ t: any MTLtexture", 1), ("_ t: any MTLT", 1),
            ("_ e: any Swift::Error", 0), ("_ k: any AnyKeyPath & Sendable", 0), ("_ k: any Other.KeyPath<A, B> & Sendable", 1),
            ("_ k: any KeyPath<A, B> & Swift::Sendable", 0), ("_ k: any KeyPath<A, B> & P", 1), ("_ k: any KeyPath<A, B> & Sendable & P", 1),
            ("_ k: any [Int] & Sendable", 1),
        ])
        func `a type the language, a framework or a key path fixes is admitted, and one like it is not`(parameter: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`existential parameter Tests`.findings("func f(\(parameter)) {}").count == count)
        }

        @Test
        func `an existential that is the parameter's whole type is told apart from one inside it`() {
            func message(_ type: Swift::String) -> Swift::String? {
                `Lint.Rule Tests`.`existential parameter Tests`.findings("func f(_ a: \(type)) {}").first?.message
            }
            let whole = message("any P")
            #expect(whole != nil)
            for type in ["sending any P", "(any P)?", "(any P)"] { #expect(message(type) == whole, "\(type)") }
            for type in ["[any P]", "(any P, Int)", "Box<any P>"] { #expect(message(type) != whole, "\(type)") }
        }

        @Test(arguments: [
            ("repeat any A.Loading<Record, each V>", 0), ("repeat any A.Loading<each V>", 1), ("repeat any Loading", 1), ("repeat some Loading<Record, each V>", 0),
            ("repeat any Loading<Record, Value>", 1),
        ])
        func `a pack is admitted where one argument is fixed and another is of the pack`(type: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`existential parameter Tests`.findings("func f<each V>(_ a: \(type)) {}").count == count)
        }

        @Test(arguments: [
            ("struct P: BuildToolPlugin { func createBuildCommands(context: Context, target: any Target) {} }", 0),
            ("struct P: PackagePlugin.BuildToolPlugin { func createBuildCommands(context: Context, target: any PackagePlugin.Target) {} }", 0),
            ("struct P { func createBuildCommands(context: Context, target: any Target) {} }", 1),
            ("struct P: BuildToolPlugin { func createBuildCommands(target: any Target) {} }", 1),
            ("struct P: BuildToolPlugin { func createBuildCommands(context: Context, to: any Target) {} }", 1),
            ("struct P: BuildToolPlugin { func createBuildCommands(context: Context, target: any Other) {} }", 1),
            ("struct V: MarkupVisitor { func defaultVisit(markup: any Markup) {} }", 1),
            ("struct V: MarkupVisitor { func defaultVisit(_ markup: any Other) {} }", 1),
            ("struct V: Encodable { func encode(into encoder: any Encoder) {} }", 1),
            ("struct V: Decodable { init(from decoder: any Decoder) {} }", 0),
            ("struct V: Decodable { init(with decoder: any Decoder) {} }", 1),
            ("struct V: Decodable { subscript(from decoder: any Decoder) -> Int { 0 } }", 1),
            ("struct V { struct W: Encodable {}; func encode(to encoder: any Encoder) {} }", 1),
            ("struct V: Encodable { struct W { func encode(to encoder: any Encoder) {} } }", 1),
        ])
        func `a requirement's witness is admitted with its exact shape, in the type that conforms`(source: Swift::String, count: Swift::Int) {
            #expect(`Lint.Rule Tests`.`existential parameter Tests`.findings(source).count == count)
        }
    }
#endif
