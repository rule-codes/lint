#if Check
    import Lint_Check
    import Lint_Check_Swift_Format
    import Testing

    extension `Lint Check Swift Format Tests` {
        @Suite struct Retroactive {}
    }

    extension `Lint Check Swift Format Tests`.Retroactive {
        typealias Support = `Lint Check Swift Format Tests`

        static let rule = "error: [AvoidRetroactiveConformances] do not declare retroactive conformances"

        static func lines(_ conformance: Swift::String, protocols: Swift::String, at lines: [Swift::Int] = [1]) throws -> [Swift::Int] {
            let measurement = Support.measurement(of: try Support.subject(), lines.map { "/w/p/Sources/A.swift:\($0):1: \(rule)" })
            let texts = ["/w/p/Sources/A.swift": conformance, "/w/p/Sources/B.swift": protocols]
            return Support.findings(measurement.admitting { texts[$0] }).map { Swift::Int($0.diagnostic.location.line.underlying) }
        }

        @Test(arguments: [
            "extension A.B { protocol View: Other.View {} }",
            "extension A { struct B { protocol View: Other.View {} } }",
            "extension A { enum B { protocol View: Other.View {} } }",
            "extension A { final class B { protocol View: Other.View {} } }",
            "extension A.B { protocol `View`: Other.`View` {} }",
            "extension A.B { protocol Middle: Other.View {}; protocol View: Middle {} }",
            "struct Before {}; enum Between { class Inner {} }; extension Other {}; extension A.B { protocol View: Other.View {} }",
        ])
        func `a conformance the package's own protocol refines is admitted, wherever that protocol is nested`(protocols: Swift::String) throws {
            #expect(try Self.lines("extension Int: A.B.View, @retroactive Other.View {}", protocols: protocols).isEmpty)
        }

        @Test
        func `a protocol is found by the end of its name on either side`() throws {
            let protocols = "extension A.B { protocol View: Other.View {} }"
            #expect(try Self.lines("extension Int: B.View, @retroactive Other.View {}", protocols: protocols).isEmpty)
            #expect(try Self.lines("extension Int: M.A.B.View, @retroactive Other.View {}", protocols: protocols).isEmpty)
            #expect(try Self.lines("extension Int: A.B.View, @retroactive View {}", protocols: protocols).isEmpty)
            #expect(try Self.lines("extension Int: A.B.View, @retroactive M.Other.View {}", protocols: protocols).isEmpty)
        }

        @Test(arguments: [
            ("extension Int: A.View, @retroactive Other.View {}", "extension A { protocol View {} }"),
            ("extension Int: A.View, @retroactive Other.View, @retroactive Third {}", "extension A { protocol View: Other.View {} }"),
            ("extension Int: @retroactive Other.View {}", "extension A { protocol View: Other.View {} }"),
            ("extension Int: @unchecked Sendable, A.View {}", "extension A { protocol View: Other.View {} }"),
            ("extension Int: C.View, @retroactive Other.View {}", "extension C { protocol View {} }\nextension A { protocol View: Other.View {} }"),
            ("extension Int {}", "extension A { protocol View: Other.View {} }"),
            ("struct Int: A.View {}", "extension A { protocol View: Other.View {} }"),
        ])
        func `any other conformance stays found`(conformance: Swift::String, protocols: Swift::String) throws {
            #expect(try Self.lines(conformance, protocols: protocols) == [1])
        }

        @Test
        func `protocols that refine each other end the search`() throws {
            let protocols = "protocol P: Q {}; protocol Q: P {}"
            #expect(try Self.lines("extension Int: P, @retroactive Other.View {}", protocols: protocols) == [1])
        }

        @Test
        func `the extension is the one whose head holds the line of the finding`() throws {
            let conformance = "extension Int:\n    A.View,\n    @retroactive Other.View\n{\n    var a: Int { 1 }\n}"
            let protocols = "extension A { protocol View: Other.View {} }"
            #expect(try Self.lines(conformance, protocols: protocols, at: [1, 3, 4, 5]) == [5])
            #expect(try Self.lines("\n" + conformance, protocols: protocols, at: [1, 2]) == [1])
        }

        @Test
        func `a finding stays where the text of its file cannot be read`() throws {
            let measurement = Support.measurement(of: try Support.subject(), ["/w/p/Sources/A.swift:1:1: \(Self.rule)"])
            #expect(Support.findings(measurement.admitting { _ in nil }).count == 1)
        }

        @Test
        func `each file is read once, and none where no retroactive conformance was found`() throws {
            var read: [Swift::String] = []
            let retroactive = Support.measurement(of: try Support.subject(), [1, 2].map { "/w/p/Sources/A.swift:\($0):1: \(Self.rule)" })
            _ = retroactive.admitting {
                read.append($0)
                return ""
            }
            #expect(read == ["/w/p/Sources/A.swift", "/w/p/Sources/B.swift"])
            read = []
            let other = Support.measurement(of: try Support.subject(), ["/w/p/Sources/A.swift:1:1: error: [Spacing] x"])
            #expect(
                Support.findings(
                    other.admitting {
                        read.append($0)
                        return ""
                    }
                ).count == 1
            )
            _ = Support.measurement(of: try Support.subject(), status: 0).admitting {
                read.append($0)
                return ""
            }
            #expect(read.isEmpty)
        }

        @Test
        func `the refused repair of a file goes with its last finding, a suppressed finding counted`() throws {
            let texts = [
                "/w/p/Sources/A.swift": "extension Int: A.View, @retroactive Other.View {}",
                "/w/p/Sources/B.swift": "extension A { protocol View: Other.View {} }",
            ]
            let lines = ["/w/p/Sources/A.swift:1:1: \(Self.rule)", "/w/p/Sources/B.swift:1:1: error: [Spacing] x"]
            let measurement = Support.measurement(of: try Support.subject(), lines)
            let admitted = measurement.admitting { texts[$0] }
            #expect(Support.findings(admitted).map(\.diagnostic.identifier) == ["Spacing"])
            #expect(admitted.repairs.map(\.file) == ["/w/p/Sources/B.swift"])

            let held = Support.measurement(of: try Support.subject(), lines + ["/w/p/Sources/A.swift:1:1: error: [Spacing] y"])
                .suppressing { $0.diagnostic.identifier == "Spacing" }
                .admitting { texts[$0] }
            guard case .clean = held.verdict else {
                Issue.record("expected a clean verdict, got \(held.verdict)")
                return
            }
            #expect(held.suppressions.count == 2)
            #expect(held.repairs.map(\.file) == ["/w/p/Sources/A.swift", "/w/p/Sources/B.swift"])
        }
    }
#endif
