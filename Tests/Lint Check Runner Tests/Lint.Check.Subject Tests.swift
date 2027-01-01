#if Check
    import Byte
    import Git
    import Lint_Check_Runner
    import Lint_Check
    import Testing

    private func bytes(_ text: Swift.String) -> [Byte] { [Byte](utf8: text) }

    private func subject(_ paths: [Git.Path], root: Swift.String = "/repo") -> Lint.Check.Subject {
        .init(
            identity: "rule-codes/example@0123456789abcdef0123456789abcdef01234567",
            root: root,
            artifacts: paths.map {
                .init(path: $0, kind: .swift, purpose: .governedSource, provenance: .authored, digest: .init("00"))
            }
        )
    }

    @Test
    func `a file whose leading comments carry the swift-format directive is generated`() {
        #expect(Lint.Check.Subject.isGenerated(bytes("// swift-format-ignore-file\nenum A {}\n")))
        #expect(Lint.Check.Subject.isGenerated(bytes("// swift-format-ignore-file\r\n// swiftlint:disable all\n\nimport B\n")))
        #expect(Lint.Check.Subject.isGenerated(bytes("// Generated.\n/* by a tool */\n\n// swift-format-ignore-file\nenum A {}\n")))
        #expect(Lint.Check.Subject.isGenerated(bytes("\u{FEFF}// swift-format-ignore-file\n")))
        #expect(Lint.Check.Subject.isGenerated(bytes("// swift-format-ignore-file")))
    }

    @Test
    func `a file without the directive before its first token is not generated`() {
        #expect(!Lint.Check.Subject.isGenerated(bytes("enum A {}\n// swift-format-ignore-file\n")))
        #expect(!Lint.Check.Subject.isGenerated(bytes("/// swift-format-ignore-file\nenum A {}\n")))
        #expect(!Lint.Check.Subject.isGenerated(bytes("// swift-format-ignore-file: reason\nenum A {}\n")))
        #expect(!Lint.Check.Subject.isGenerated(bytes("/* // swift-format-ignore-file */\nenum A {}\n")))
        #expect(!Lint.Check.Subject.isGenerated(bytes("")))
    }

    @Test
    func `the search for the directive passes every kind of comment and stops at the first token`() {
        for text in [
            "#!/usr/bin/env swift\n// swift-format-ignore-file\n", " \t\u{B}\u{C}\r\n// swift-format-ignore-file",
            "/* /* inner */ outer */// swift-format-ignore-file", "/**/// swift-format-ignore-file", "/* * / */\n// swift-format-ignore-file",
        ] {
            #expect(Lint.Check.Subject.isGenerated(bytes(text)), "\(text)")
        }
        for text in [
            "/", "/ / swift-format-ignore-file", "/*", "/* /* */ // swift-format-ignore-file", "/*/ // swift-format-ignore-file",
            "#!// swift-format-ignore-file", "#!", "# // swift-format-ignore-file", "//", "/* open *",
        ] {
            #expect(!Lint.Check.Subject.isGenerated(bytes(text)), "\(text)")
        }
    }

    @Test
    func `the linted paths leave out generated files and the directories swift-linter does not walk`() {
        let subject = subject([
            "Package.swift",
            "Sources/A/A.swift",
            "Sources/A/A.kernels.swift",
            "Sources/A/A.docc/Snippet.swift",
            "Benchmarks/.benchmarks/Run.swift",
            "Sources/A/DerivedData.swift",
        ])
        #expect(
            subject.linted(generated: ["Sources/A/A.kernels.swift"]) == [
                "Package.swift",
                "Sources/A/A.swift",
                "Sources/A/DerivedData.swift",
            ]
        )
    }
#endif
