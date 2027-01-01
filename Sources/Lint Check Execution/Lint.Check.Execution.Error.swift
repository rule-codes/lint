#if Check
    extension Lint.Check.Execution {
        public enum Error: Swift.Error, Sendable, Equatable {
            case duplicate(Lint.Check.Engine.ID)
        }
    }
#endif
