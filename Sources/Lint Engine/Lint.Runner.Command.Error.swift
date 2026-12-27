#if Runner
    public import Lint_Place

    extension Lint.Runner.Command {
        public enum Error: Swift.Error, Swift.Equatable {
            case unknownOption(Swift.String)
            case usage(Swift.String)
        }
    }

    extension Lint.Runner.Command.Error: Swift.Hashable {}
#endif
