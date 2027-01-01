#if Check
    extension Lint.Check.Repair {
        public enum Capability: Hashable, Sendable {
            case automatic
            case guarded
            case transactional
            case unavailable(Lint.Check.Reason)
        }
    }
#endif
