public import Cardinal
public import Lint_Place

extension Lint.Rule.Control {
    public enum Expectation: Hashable, Sendable {
        case clean
        case findings(Cardinal)
    }
}

extension Lint.Rule.Control.Expectation {
    @inlinable
    public var count: Swift::Int {
        switch self {
        case .clean: 0
        case .findings(let count): Swift::Int(clamping: count)
        }
    }
}
