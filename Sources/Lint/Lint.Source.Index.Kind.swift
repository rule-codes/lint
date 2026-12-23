public import Lint_Place

extension Lint.Source.Index {

    public enum Kind: Sendable, Hashable {

        case `struct`

        case `enum`

        case `class`

        case `actor`

        case `protocol`
    }
}
