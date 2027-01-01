#if Check
    extension Lint.Check.Artifact {
        public enum Purpose: Hashable, Sendable {
            case governedSource
            case generatedPolicy
            case control(Control)
        }
    }

    extension Lint.Check.Artifact.Purpose: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
