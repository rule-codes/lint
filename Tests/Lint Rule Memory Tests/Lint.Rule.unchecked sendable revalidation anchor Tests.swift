#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Memory

    extension `Lint.Rule Tests` {
        @Suite
        struct `unchecked sendable revalidation anchor Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests` {
        static func findings(
            in source: Swift::String,
            file: Swift::String = "Sources/X/Test.swift"
        )
            -> [Diagnostic.Record]
        {
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name(file))
            return Lint.Rule.`unchecked sendable revalidation anchor`.observe(parsed, .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.Unit {
        @Test
        func `compiler-limitation context with no anchor is flagged`() {
            let source = """
                // WHY: Category D — structural Sendable workaround.
                // (missing WHEN TO REMOVE and TRACKING)
                extension Container: @unchecked Sendable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            let count = findings.count
            #expect(count == 1)
            if count == 1 {
                #expect(findings[0].identifier == "unchecked sendable revalidation anchor")
                #expect(findings[0].severity == .warning)
            }
        }

        @Test
        func `compiler-limitation context with anchor missing TRACKING is flagged`() {
            let source = """
                // WHY: Compiler can't prove conditional Sendable for raw-pointer storage.
                // WHEN TO REMOVE: When compiler gains structural Sendable inference.
                // (missing TRACKING)
                extension Container.Variant: @unchecked Sendable where Element: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `WORKAROUND header without three markers is flagged`() {
            let source = """
                // WORKAROUND: @unchecked Sendable on type-erased clock storage.
                public struct AnyClock: @unchecked Sendable {
                    private let _erased: () -> Int
                }
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `until Swift X-Y context missing TRACKING is flagged`() {
            let source = """
                // WHY: Atomic<T> can't conform to Sendable when T: ~Copyable.
                // WHEN TO REMOVE: until Swift 6.5 lands compiler fix.
                public final class Holder: @unchecked Sendable {
                    private var atomic: UnsafeMutablePointer<Int>?
                }
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.count == 1)
        }

        @Test
        func `category D struct with no remove or tracking is flagged`() {
            let source = """
                // WHY: Category D — structural Sendable workaround. UnsafeMutablePointer
                // WHY: blocks structural inference.
                public struct Buffer: @unchecked Sendable {
                    private let storage: UnsafeMutablePointer<UInt8>
                }
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.count == 1)
        }
    }

    extension `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.`Edge Case` {
        @Test
        func `naked unchecked Sendable with no leading comment is not flagged`() {
            let source = """
                extension Container: @unchecked Sendable where Element: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `complete anchor with all three markers is not flagged`() {
            let source = """
                // WHY: Category D — structural Sendable workaround (SP-2).
                // WHEN TO REMOVE: When compiler gains structural Sendable inference through @_rawLayout types.
                // TRACKING: unsafe-audit-findings.md Category D SP-2.
                public struct Storage: @unchecked Sendable {
                    private let _raw: UnsafeMutableRawPointer
                }
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `semantic-responsibility justification is out of scope`() {
            let source = """
                // I take semantic responsibility: callers must externally synchronize access.
                public struct ManualSync: @unchecked Sendable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `prose mentioning unchecked Sendable without indicator keywords is not flagged`() {
            let source = """
                /// This type uses an unchecked conformance for performance reasons.
                extension Coordinator: @unchecked Sendable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `unchecked Codable (not Sendable) is not flagged`() {
            let source = """
                public struct Container: @unchecked Codable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `plain Sendable without unchecked is not flagged`() {
            let source = """
                public struct ValueType: Sendable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }

        @Test
        func `multi-line WHY-prefix anchor with all three markers is not flagged`() {
            let source = """
                // WHY: Type-erased clock struct. Stored fields are @Sendable closures +
                // WHY: generic D: DurationProtocol & Hashable (without Sendable). No
                // WHY: synchronization, no ~Copyable.
                // WHEN TO REMOVE: When compiler gains structural Sendable inference through
                // WHEN TO REMOVE: @Sendable closure storage and generic parameters.
                // TRACKING: unsafe-audit-findings.md Category D SP-7.
                public struct AnyClock: @unchecked Sendable {}
                """
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: source)
            #expect(findings.isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.`Edge Case` {
        @Test(arguments: [
            "// the compiler cannot see it", "// the compiler can't see it", "// the compiler cant see it", "// the Compiler doesn't see it", "// the compiler doesnt see it",
            "// the compiler won't see it", "// the compiler wont see it", "// a compiler limitation", "// the compiler infers less", "// the compiler proves less",
            "// until Swift 7", "// for @_rawLayout", "// a workaround", "// Category D", "/// a workaround", "/* a workaround */", "/** a workaround */",
        ])
        func `a comment that blames the compiler asks for the three markers`(comment: Swift::String) {
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: "\(comment)\nstruct A: @unchecked Sendable {}")
            #expect(findings.map { $0.message.hasSuffix("Missing: WHY:, WHEN TO REMOVE:, TRACKING:.") } == [true], "\(findings)")
        }

        @Test func `a comment on the compiler alone asks for nothing`() {
            #expect(`Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: "// the compiler\nstruct A: @unchecked Sendable {}").isEmpty)
            #expect(`Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: "// a workaround\nstruct A {}").isEmpty)
        }

        @Test(arguments: [("WHY:", "WHEN TO REMOVE:, TRACKING:"), ("WHEN TO REMOVE:", "WHY:, TRACKING:"), ("TRACKING:", "WHY:, WHEN TO REMOVE:")])
        func `the finding names the markers that are missing`(marker: Swift::String, missing: Swift::String) {
            let findings = `Lint.Rule Tests`.`unchecked sendable revalidation anchor Tests`.findings(in: "// a workaround\n// \(marker) a\nstruct A: @unchecked Sendable {}")
            #expect(findings.map { $0.message.hasSuffix("Missing: \(missing).") } == [true], "\(findings)")
        }
    }
#endif
