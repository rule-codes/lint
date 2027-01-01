#if Check
    public import Byte
    public import Git
    import Product_Macro
    extension Lint.Check.Repair.Staged {
        @Memberwise
        public struct File: Hashable, Sendable {
            public let path: Git.Path
            public let contents: [Byte]
        }
    }
#endif
