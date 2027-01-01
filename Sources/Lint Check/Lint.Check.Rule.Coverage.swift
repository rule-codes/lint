#if Check
    extension Lint.Check.Rule {
        public enum Coverage: Hashable, Sendable {
            case measured
            case unmeasured(Lint.Check.Reason)
        }
    }
#endif
