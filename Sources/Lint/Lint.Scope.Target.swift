extension Lint.Scope {

    @frozen public enum Target {}
}

extension Lint.Scope.Target {

    public static func name(of path: Lint.Source.Path) -> Swift::String? {
        Lint.Place(path).target
    }

    public static func named(
        _ path: Lint.Source.Path,
        suffix: Swift::String
    ) -> Swift::Bool {
        Guidance.Condition<Lint.Place>.target(ending: suffix)(Lint.Place(path))
    }

    public static func isTest(_ path: Lint.Source.Path) -> Swift::Bool {
        Guidance.Condition<Lint.Place>.tests(Lint.Place(path))
    }
}
