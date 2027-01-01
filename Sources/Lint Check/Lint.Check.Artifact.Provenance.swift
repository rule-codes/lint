#if Check
    extension Lint.Check.Artifact {
        public enum Provenance: Hashable, Sendable {
            case authored
            case generated(Generated)
        }
    }

    extension Lint.Check.Artifact.Provenance: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
