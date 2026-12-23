public import Lint_Place

extension Lint.Scope {

    @frozen public enum Target {}
}

extension Lint.Scope.Target {

    public static func name(of path: Lint.Source.Path) -> Swift::String? {
        Lint.Place(path.underlying).target
    }

    public static func named(
        _ path: Lint.Source.Path,
        suffix: Swift::String
    ) -> Swift::Bool {
        Guidance.Condition<Lint.Place>.target(ending: suffix)(Lint.Place(path.underlying))
    }

    public static func isTest(_ path: Lint.Source.Path) -> Swift::Bool {
        Guidance.Condition<Lint.Place>.tests(Lint.Place(path.underlying))
    }
}
