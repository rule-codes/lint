import Lint_Place

#if Rule
    import File_System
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
            #expect(!Lint.Rule.Scope.File.isManifest("/"))
        }
    }

    extension `Lint.Rule.Scope.Index Tests` {
        @Test
        func `an attribute counts beside a conditional one`() {
            let source = Lint.Source.parsed(from: "#if DEBUG\n@MainActor\n#endif\n@Observable class Model {}\n@objc class Other {}")
            #expect(Lint.Rule.Scope.Index(tree: source.tree).observables == ["Model"])
        }

        @Test
        func `a folder is no file, a file is no folder, and what is absent is neither and has no entries`() throws {
            let fixture = try Lint.Source.Fixture(files: ["Sources/B.swift": "let b = 1", "Sources/A.swift": ""])
            let folder = fixture.root + "/Sources"
            #expect(Lint.Rule.Scope.File.isDirectory(folder))
            #expect(!Lint.Rule.Scope.File.isFile(folder))
            #expect(Lint.Rule.Scope.File.isFile(folder + "/B.swift"))
            #expect(!Lint.Rule.Scope.File.isDirectory(folder + "/B.swift"))
            #expect(Lint.Rule.Scope.File.text(at: folder + "/B.swift") == "let b = 1")
            #expect(try Lint.Rule.Scope.File.entries(in: File.Directory(validating: folder)) == ["A.swift", "B.swift"])
            #expect(try Lint.Rule.Scope.File.sources(under: File.Directory(validating: fixture.root)) == [folder + "/A.swift", folder + "/B.swift"])
            let absent = fixture.root + "/Absent"
            #expect(!Lint.Rule.Scope.File.isDirectory(absent))
            #expect(!Lint.Rule.Scope.File.isFile(absent))
            #expect(Lint.Rule.Scope.File.text(at: absent) == nil)
            #expect(try Lint.Rule.Scope.File.entries(in: File.Directory(validating: absent)).isEmpty)
        }

        @Test
        func `the root of a file is found through the separators of Windows`() throws {
            let fixture = try Lint.Source.Fixture(files: ["Sources/A.swift": ""])
            let source = Lint.Source.parsed(from: "", file: Lint.Source.Name(fixture.root + "\\Sources\\A.swift"), path: "Sources/A.swift")
            #expect(Lint.Rule.Scope.File.root(of: source) == fixture.root)
        }
    }

    extension `Lint.Rule.Scope.Index Tests` {
        @Test(arguments: [
            ("/", true), ("/a", true), ("A:/", true), ("z:/a", true), ("@:/a", false), ("[:/a", false), ("1:/a", false), ("AB/a", false),
            ("C:a", false), ("C:", false), ("C", false), ("", false), ("a/b", false),
        ])
        func `a path is absolute from the root or from a drive`(path: Swift::String, absolute: Bool) {
            #expect(Lint.Rule.Scope.File.isAbsolute(path) == absolute)
        }

        @Test
        func `enums, actors and extensions are indexed as structs are`() {
            let source = Lint.Source.parsed(from: "@Feature enum A {}\n@Feature actor B {}\nextension C: View {}\n@Observable actor D {}")
            let index = Lint.Rule.Scope.Index(tree: source.tree)
            #expect(index.features == ["A", "B"])
            #expect(index.views == ["C"])
            #expect(index.observables.isEmpty)
        }
    }
#endif
