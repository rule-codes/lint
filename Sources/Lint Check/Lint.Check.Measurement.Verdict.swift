#if Check
    extension Lint.Check.Measurement {
        public enum Verdict: Sendable {
            case clean
            case findings([Lint.Check.Finding])
            case unmeasured([Lint.Check.Reason])
            case notRequested
        }
    }
#endif
