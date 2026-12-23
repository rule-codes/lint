public import Lint_Place

extension Lint.Run.Policy.Channel {

    public enum Error: Swift.Error, Swift.Equatable {
        case invalid(value: Swift.String)
    }
}

extension Lint.Run.Policy.Channel.Error: Swift.Hashable {}
