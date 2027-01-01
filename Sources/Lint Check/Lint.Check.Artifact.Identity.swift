#if Check
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check.Artifact {
        @Coded
        @Memberwise
        public struct Identity: Hashable, Sendable {
            public let digest: Lint.Check.Artifact.Digest
            public let schema: Lint.Check.Artifact.Schema
        }
    }
#endif
