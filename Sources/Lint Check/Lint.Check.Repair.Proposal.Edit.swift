#if Check
    public import Byte
    import Product_Macro

    extension Lint.Check.Repair.Proposal {
        @Memberwise
        public struct Edit: Hashable, Sendable {
            public let path: Swift.String
            public let expected: Swift.String
            public let replacement: [Byte]
        }
    }
#endif
