public import Lint_Place
public import Text

extension Lint.Source.Index {

    public struct Import: Sendable, Hashable {

        public var module: Swift::String

        public var clauses: [Clause]

        public var line: Text.Line.Number

        @inlinable
        public init(module: Swift::String, clauses: [Clause], line: Text.Line.Number) {
            self.module = module
            self.clauses = clauses
            self.line = line
        }
    }
}

extension Lint.Source.Index.Import {

    @inlinable
    public func isGuarded(
        by allowed: Swift::Set<Swift::String>,
        among names: Swift::Set<Swift::String>
    ) -> Swift::Bool {
        clauses.contains { clause in
            let named = clause.identifiers.intersection(names)
            guard !named.isEmpty else { return false }
            return clause.isConjunction ? !named.isDisjoint(with: allowed) : named.isSubset(of: allowed)
        }
    }

    @inlinable
    public func guards(among names: Swift::Set<Swift::String>) -> Swift::Set<Swift::String> {
        clauses.last { !$0.identifiers.isDisjoint(with: names) }?.identifiers.intersection(names) ?? []
    }
}
