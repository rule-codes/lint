#if Check
    extension Lint.Check.Artifact {
        public enum Kind: Swift.String, Hashable, Sendable, JSON.Coded {
            case swift
            case configuration
        }
    }

    extension Lint.Check.Artifact.Kind: Comparable {
        public static func < (lhs: Self, rhs: Self) -> Swift.Bool { lhs.rawValue < rhs.rawValue }
    }
#endif
