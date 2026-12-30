public import Lint_Place

extension Lint.Source.Index.Import {

    public struct Clause: Sendable, Hashable {

        public var alternatives: Swift::Set<Swift::Set<Swift::String>>

        @inlinable
        public init(alternatives: Swift::Set<Swift::Set<Swift::String>>) {
            self.alternatives = alternatives
        }
    }
}

extension Lint.Source.Index.Import.Clause {

    @inlinable
    public var identifiers: Swift::Set<Swift::String> {
        alternatives.reduce(into: []) { $0.formUnion($1) }
    }

    @inlinable
    public func implies(_ names: Swift::Set<Swift::String>) -> Swift::Bool {
        alternatives.allSatisfy { !$0.isDisjoint(with: names) }
    }
}
