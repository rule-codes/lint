public import Lint_Place

extension Lint.Driver {

    public enum Error: Swift.Error, Equatable, Sendable {
        case resolutionFailed(description: Swift.String)
    }
}

extension Lint.Driver.Error: Swift.Hashable {}
