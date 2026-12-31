public import Lint_Place

extension Lint.Driver.Nested {

    public enum Error: Swift.Error {
        case spawnFailed(
            consumerPackageRoot: Swift.String,
            description: Swift.String
        )
        case staleResolutionInvalidationFailed(
            consumerPackageRoot: Swift.String,
            description: Swift.String
        )
    }
}

extension Lint.Driver.Nested.Error: Swift.Equatable {}
extension Lint.Driver.Nested.Error: Swift.Hashable {}
