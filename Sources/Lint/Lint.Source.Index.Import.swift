public import Text

extension Lint.Source.Index {

    /// One `import` declaration and the `#if` clauses enclosing it, outermost first.
    public struct Import: Sendable, Hashable {

        public var module: Swift::String

        public var clauses: [Clause]

        /// The line the declaration starts on, counted from one.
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

    @available(*, deprecated, message: "rewrite: init(module: $0, clauses: $1, line: Text.Line.Number(UInt($2)))")
    @inlinable
    public init(module: Swift::String, clauses: [Clause], line: Swift::Int) {
        self.init(module: module, clauses: clauses, line: Text.Line.Number(UInt(line)))
    }
}

extension Lint.Source.Index.Import {

    /// Whether the import compiles only when one of `allowed` is on, judged over the clause
    /// identifiers that are in `among`: a conjunction (`#if A && B`) guards when it names one of
    /// `allowed`; any other condition (`#if A || B`) only when every identifier it names is.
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

    /// The identifiers in `names` that the innermost clause naming any of them names; empty
    /// when no clause does.
    @inlinable
    public func guards(among names: Swift::Set<Swift::String>) -> Swift::Set<Swift::String> {
        clauses.last { !$0.identifiers.isDisjoint(with: names) }?.identifiers.intersection(names) ?? []
    }
}
