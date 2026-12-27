import Cardinal
import Lint
import Lint_Place
import Testing

extension Lint.License.Header {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}

        @Test
        func `complete leading block is recognized and removed`() {
            let source = """
                // Copyright (c) 2026 Example
                // Licensed under Apache License v2.0

                struct Value {}
                """
            guard case .complete(let header) = Lint.License.Header.recognize(in: source) else {
                Issue.record("expected a complete header")
                return
            }
            #expect(header.removing(from: source) == "struct Value {}")
        }

        @Test
        func `a copyright line after code is refused as interleaved`() {
            #expect(
                Lint.License.Header.recognize(in: "struct Value {}\n// Note\n// Copyright (c) 2026 Example")
                    == .refused(.interleaved)
            )
        }

        @Test
        func `ordinary leading comments are not license blocks`() {
            #expect(
                Lint.License.Header.recognize(in: "// Implementation note\nstruct Value {}")
                    == .absent
            )
        }

        @Test
        func `license words in code are not headers`() {
            #expect(
                Lint.License.Header.recognize(
                    in: "let license = \"Licensed under a commercial agreement\""
                ) == .absent
            )
        }

        @Test
        func `manifest tools directive is preserved when a later leading header is removed`() {
            let source = """
                // swift-tools-version: 6.4

                // Copyright (c) 2026 Example
                // Licensed under Apache License v2.0

                import PackageDescription
                """
            guard case .complete(let header) = Lint.License.Header.recognize(in: source) else {
                Issue.record("expected a complete header after the tools directive")
                return
            }
            #expect(
                header.removing(from: source)
                    == "// swift-tools-version: 6.4\n\nimport PackageDescription"
            )
        }

        @Test
        func `manifest tools directive directly above the header is preserved on removal`() {
            let source = """
                // swift-tools-version: 6.4
                // Copyright (c) 2026 Example
                // Licensed under Apache License v2.0

                import PackageDescription
                """
            guard case .complete(let header) = Lint.License.Header.recognize(in: source) else {
                Issue.record("expected a complete header after the tools directive")
                return
            }
            #expect(
                header.removing(from: source)
                    == "// swift-tools-version: 6.4\n\nimport PackageDescription"
            )
        }

        @Test
        func `partial leading license block refuses removal`() {
            #expect(
                Lint.License.Header.recognize(
                    in: "// Licensed under Apache License v2.0\nstruct Value {}"
                ) == .refused(.missingCopyright)
            )
        }

        @Test
        func `interleaved license marker refuses removal`() {
            #expect(
                Lint.License.Header.recognize(
                    in: "struct Value {}\n// Licensed under Apache License v2.0"
                ) == .refused(.interleaved)
            )
        }

        @Test(arguments: [(.max, .max), (.max, 0), (0, .max), (1, .max), (3, 0), (1, 2)] as [(UInt, UInt)])
        func `a header that reaches past the last line is not removed`(start: UInt, count: UInt) {
            let header = Lint.License.Header(start: Cardinal(start), count: Cardinal(count), text: "")
            #expect(header.removing(from: "a\nb") == nil)
        }

        @Test
        func `a header of the last lines is removed`() {
            #expect(Lint.License.Header(start: 1, count: 1, text: "").removing(from: "a\nb") == "a")
            #expect(Lint.License.Header(start: 0, count: 2, text: "").removing(from: "a\nb")?.isEmpty == true)
            #expect(Lint.License.Header(start: 2, count: 0, text: "").removing(from: "a\nb") == "a\nb")
        }
    }
}

extension Lint.License.Header.Test.`Edge Case` {
    @Test(
        arguments: [
            ("// Copyright 2026 Example\n\nstruct A {}", .refused(.missingLicenseGrant)),
            ("// See the license\nstruct A {}", .refused(.missingCopyright)),
            ("// Copyright A\n// Licensed under B\n\n// Copyright C\n// Licensed under D\n", .refused(.interleaved)),
            ("// Copyright A\n// Licensed under B", .complete(.init(start: 0, count: 2, text: "// Copyright A\n// Licensed under B"))),
            (
                "\n\t// Copyright A\n  // LICENSED UNDER B\n \t\nlet a = 1",
                .complete(.init(start: 1, count: 2, text: "\t// Copyright A\n  // LICENSED UNDER B"))
            ),
            ("let a = 1\n\t// Note", .absent),
            ("// swift-tools-version: 6.4 // See the license\nlet a = 1", .absent),
            ("let a = 1\nlet b = \"copyright\"", .absent),
            ("", .absent),
        ] as [(Swift::String, Lint.License.Header.Recognition)]
    )
    func `a header is one block above the code with a copyright and a grant`(
        source: Swift::String,
        recognition: Lint.License.Header.Recognition
    ) {
        #expect(Lint.License.Header.recognize(in: source) == recognition)
    }

    @Test(
        arguments: [
            ("a\nh\nb", 1, "a\n\nb"),
            ("a\n \t\nh\n\t\n \nb", 2, "a\n \t\nb"),
            ("h\n\nb", 0, "b"),
            ("a\nh\n\n", 1, "a"),
        ] as [(Swift::String, Cardinal, Swift::String)]
    )
    func `one blank line stays between what stands above and below a removed header`(
        source: Swift::String,
        start: Cardinal,
        removed: Swift::String
    ) {
        #expect(Lint.License.Header(start: start, count: 1, text: "h").removing(from: source) == removed)
    }
}
