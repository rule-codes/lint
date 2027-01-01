#if Check
    extension Lint.Check.Repair.Evidence {
        public enum Disposition: Hashable, Sendable {
            case unchanged
            case edits([Edit])
            case refused(Lint.Check.Reason)
        }
    }
#endif
