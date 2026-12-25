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
#endif
