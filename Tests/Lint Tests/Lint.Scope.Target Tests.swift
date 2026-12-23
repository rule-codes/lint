import Lint
import Lint_Place
import Testing

@Suite struct `Lint.Scope.Target Tests` {

    @Test(
        arguments: [
            ("Sources/Example SQL/File.swift", "Example SQL"),
            ("nested/Tests/Example Tests/Folder/File.swift", "Example Tests"),
            ("Sources/File.swift", nil),
            ("Package.swift", nil),
        ] as [(Lint.Source.Path, Swift.String?)]
    )
    func `a target is the folder under Sources or Tests`(path: Lint.Source.Path, name: Swift.String?) {
        #expect(Lint.Scope.Target.name(of: path) == name)
    }

    @Test
    func `a target is named with a suffix when a name stands before it`() {
        #expect(Lint.Scope.Target.named("Sources/Example SQL/File.swift", suffix: " SQL"))
        #expect(!Lint.Scope.Target.named("Sources/Example/File.swift", suffix: " SQL"))
        #expect(!Lint.Scope.Target.named("Sources/SQL/File.swift", suffix: "SQL"))
        #expect(!Lint.Scope.Target.named("Package.swift", suffix: "SQL"))
    }

    @Test
    func `only a file under the package's Tests is a test`() {
        #expect(Lint.Scope.Target.isTest("Tests/Example Tests/File.swift"))
        #expect(!Lint.Scope.Target.isTest("Sources/Tests/File.swift"))
        #expect(!Lint.Scope.Target.isTest("Tests.swift"))
    }
}
