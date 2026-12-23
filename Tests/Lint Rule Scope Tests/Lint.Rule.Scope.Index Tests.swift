import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Scope
    import Lint_Rule_Test_Support
    import SwiftSyntax
    import Testing

    @Suite struct `Lint.Rule.Scope.Index Tests` {

        @Test
        func `the index of a file holds the views, observables and features of its whole package`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": "",
                "Sources/App/Screen.swift": "struct Screen: View {}\n@View struct Written {}\nenum Plain {}",
                "Sources/App/Style.swift": "extension Screen { struct Style: SwiftUI.ButtonStyle {} }",
                "Sources/App/Bridge.swift": "struct Bridge: NSViewRepresentable {}",
                "Sources/App/Model.swift": "@Observable final class Model {}\n@Observable struct Value {}\nactor Worker {}",
                "Sources/App/Counter.swift": "@Feature struct Counter {}",
                "Sources/App/App.docc/Sample.swift": "struct Sample: View {}",
                "Sources/App/notes.txt": "struct Note: View {}",
                ".build/checkouts/other/Other.swift": "struct Other: View {}",
            ])
            let index = Lint.Rule.Scope.Index.of(fixture.parsed("Sources/App/Screen.swift"))
            #expect(index.views == ["Screen", "Written", "Screen.Style"])
            #expect(index.representables == ["Bridge"])
            #expect(index.observables == ["Model"])
            #expect(index.features == ["Counter"])
            #expect(Lint.Rule.Scope.Index.of(fixture.parsed("Sources/App/Screen.swift")) == index)
        }

        @Test
        func `a name matches a name that ends in it, whole components alone`() {
            #expect(Lint.Rule.Scope.Index.matches("Screen", in: ["Screen"]))
            #expect(Lint.Rule.Scope.Index.matches("Style", in: ["Screen.Style"]))
            #expect(Lint.Rule.Scope.Index.matches("App.Screen", in: ["Screen"]))
            #expect(!Lint.Rule.Scope.Index.matches("creen", in: ["Screen"]))
        }

        @Test(arguments: ["Sources/App/Screen.swift", "C:/work/Sources/App/Screen.swift", "/absent/Sources/App/Screen.swift", "1:/Sources/App/Screen.swift"])
        func `a file whose package is not on disk has no root`(file: Swift::String) {
            let source = Lint.Source.parsed(from: "", file: Lint.Source.Name(file), path: "Sources/App/Screen.swift")
            #expect(Lint.Rule.Scope.File.root(of: source) == nil)
        }

        @Test
        func `a manifest is Package.swift, or one for a named tools version`() {
            #expect(Lint.Rule.Scope.File.isManifest("Example/Package.swift"))
            #expect(Lint.Rule.Scope.File.isManifest("Package@swift-6.3.swift"))
            #expect(!Lint.Rule.Scope.File.isManifest("Package@swift-.swift"))
            #expect(!Lint.Rule.Scope.File.isManifest("Sources/File.swift"))
            #expect(!Lint.Rule.Scope.File.isManifest(""))
        }
    }
#endif
