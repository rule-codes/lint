#if Check
    public import Path
    import Product_Macro

    extension Lint.Check.Profile.Engine {
        @Memberwise
        public struct Configuration: Equatable, Sendable {
            public let digest: Lint.Check.Profile.Digest
            public let path: Path::Path
        }
    }
#endif
