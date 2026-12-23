public import Lint_Place

extension Lint.Rule.Configuration {

    public enum Mode: Sendable, Equatable {
        case enabled
        case disabled
    }
}
