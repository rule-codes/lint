#if Check
    extension Lint.Check.Repair {
        public enum Postcondition: Hashable, Sendable {
            case file(path: Swift.String, digest: Swift.String)
            case absent(path: Swift.String)
        }
    }
#endif
