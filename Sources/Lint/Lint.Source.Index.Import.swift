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
    public func isGuarded(by allowed: Swift::Set<Swift::String>) -> Swift::Bool {
        clauses.contains { $0.implies(allowed) }
    }

    @inlinable
    public func guards(among names: Swift::Set<Swift::String>) -> Swift::Set<Swift::String> {
        clauses.last { !$0.identifiers.isDisjoint(with: names) }?.identifiers.intersection(names) ?? []
    }
}
