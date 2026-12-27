import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Test_Support
    import SwiftParser
    import Testing

    @testable import Lint_Rule_Package

    enum `Lint.Rule Tests` {}

    extension `Lint.Rule Tests` {
        @Suite
        struct `undeclared module import Tests` {
            @Suite struct Unit {}
        }
    }

    extension `Lint.Rule Tests`.`undeclared module import Tests`.Unit {
        @Test
        func `controls hold`() {
            for outcome in Lint.Rule.`undeclared module import`.outcomes() {
                #expect(outcome.holds, "\(outcome)")
            }
        }
    }

    extension `Lint.Rule Tests`.`undeclared module import Tests`.Unit {
        @Test
        func `reports an error by default`() {
            #expect(Lint.Rule.`undeclared module import`.severity.default == .error)
        }

        @Test(arguments: [
            ("3D Systems", "_D_Systems"),
            ("Kernel.File", "Kernel_File"),
            ("Lens Macro (testable)", "Lens_Macro__testable_"),
        ])
        func `a target is imported under the name SwiftPM gives its module`(
            target: Swift.String,
            module: Swift.String
        ) {
            let control = Lint.Rule.Control(
                id: "module name",
                source: "let package = Package(name: \"fixture\", targets: [.target(name: \"\(target)\")])",
                path: "Package.swift",
                expectation: .findings(1),
                files: ["Sources/Subject/Subject.swift": "import \(module)\nimport Other_Module"]
            )
            let tree = Parser.parse(source: control.source)
            let parsed = Lint.Source.parsed(
                from: control.source,
                file: Lint.Source.Name(control.path.portable),
                path: control.path,
                index: control.index(tree: tree) { Parser.parse(source: $0) }
            )
            let findings = Lint.Rule.`undeclared module import`.observe(parsed, .warning).findings
            #expect(findings.count == 1)
            #expect(findings.first?.message.contains("`Other_Module`") == true)
        }
    }

    extension `Lint.Rule Tests`.`undeclared module import Tests`.Unit {
        static func findings(_ manifest: Swift::String) -> [Diagnostic.Record] {
            var index = Lint.Source.Index()
            index.imports["Sources/A/A.swift"] = [.init(module: "Other_Module", clauses: [], line: 1)]
            return Lint.Rule.`undeclared module import`.observe(Lint.Source.parsed(from: manifest, file: "Package.swift", index: index), .error).findings
        }

        @Test
        func `a name in a list declares its module, a name elsewhere does not`() {
            #expect(Self.findings(#"let package = Package(name: "a", targets: [.target(name: "A", dependencies: ["Other Module"])])"#).isEmpty)
            #expect(Self.findings(#"let package = Package(name: "a", targets: [.target(name: "A", path: "Other Module")])"#).count == 1)
        }

        @Test
        func `the finding stands at the first package of the manifest`() {
            let manifest = "import PackageDescription\n\nlet package = Package(name: \"a\")\nlet other = Package(name: \"b\")"
            #expect(Self.findings(manifest).map(\.location.line) == [3])
        }
    }
#endif
