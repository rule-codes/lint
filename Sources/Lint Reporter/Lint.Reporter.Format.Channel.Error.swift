#if Reporter || Runner
    public import Lint_Place
    public import Lint

    extension Lint.Reporter.Format.Channel {

        public enum Error: Swift.Error, Hashable {
            case invalid(value: Swift.String)
        }
    }
#endif
