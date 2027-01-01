#if Check
    extension Lint.Check.Report {
        public enum Scope: Swift.String, Sendable, JSON.Coded {
            case workspace
            case partial
        }
    }
#endif
