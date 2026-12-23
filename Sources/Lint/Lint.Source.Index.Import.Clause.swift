public import Lint_Place

extension Lint.Source.Index.Import {

    public struct Clause: Sendable, Hashable {

        public var identifiers: Swift::Set<Swift::String>

        public var isConjunction: Swift::Bool

        @inlinable
        public init(identifiers: Swift::Set<Swift::String>, isConjunction: Swift::Bool) {
            self.identifiers = identifiers
            self.isConjunction = isConjunction
        }
    }
}
