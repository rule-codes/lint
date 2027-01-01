#if Check
    extension Lint.Check.Artifact {
        public enum Verdict: Sendable {
            case clean
            case findings([Lint.Check.Reason])
            case unmeasured([Lint.Check.Reason])
        }
    }

    extension Lint.Check.Artifact.Verdict: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
