import Lint
import Lint_Place
import Testing

@Suite struct `Lint.Source.imports Tests` {

    @Test(
        arguments: [
            ("import Alpha\nimport struct Beta.Value\nlet a = 1", ["Alpha", "Beta"]),
            ("#if A\nimport Alpha\n#if B\nimport Beta\n#endif\n#else\nimport Gamma\n#endif", ["Alpha", "Beta", "Gamma"]),
            ("#if A\n#else\nimport Alpha\n#endif", ["Alpha"]),
            ("struct A {}", []),
        ] as [(Swift::String, Swift::Set<Swift::String>)]
    )
    func `a source's place knows the modules it imports, in every clause of a condition`(
        source: Swift::String,
        modules: Swift::Set<Swift::String>
    ) {
        #expect(Lint.Source.Parsed.fixture(source).place.imports == modules)
    }
}
