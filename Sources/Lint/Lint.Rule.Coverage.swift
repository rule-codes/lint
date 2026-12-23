public import Lint_Place

extension Lint.Rule {

    public enum Coverage: Sendable, Equatable {
        case measured
        case unmeasured(Reason)
    }
}

extension Lint.Rule.Coverage: Swift.Hashable {}
