extension Guidance.Condition<Lint.Place> {
    public static var tests: Self { .directory("Tests") }

    public static func directory(_ name: Swift::String) -> Self {
        .holds(Guidance.Fact("in \(name)/", test: Predicate { $0.directories.first.map { $0 == name } ?? false }))
    }

    public static func target(ending suffix: Swift::String) -> Self {
        .holds(
            Guidance.Fact(
                "a target named …\(suffix)",
                test: Predicate { place in place.target.map { $0.count > suffix.count && $0.hasSuffix(suffix) } ?? false }
            )
        )
    }

    public static func path(containing word: Swift::String) -> Self {
        .holds(Guidance.Fact("a path with \(word)", test: Predicate { $0.path.underlying.contains(word) }))
    }

    public static func imports(
        _ name: Swift::String,
        where matches: @escaping (Swift::String) -> Swift::Bool
    ) -> Self {
        .holds(Guidance.Fact("imports \(name)", test: Predicate { $0.imports.contains(where: matches) }))
    }
}
