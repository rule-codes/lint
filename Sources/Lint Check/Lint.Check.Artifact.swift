#if Check
    public import Git
    internal import Git_JSON
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check {
        @Coded
        @Memberwise
        public struct Artifact: Hashable, Sendable {
            public let path: Git.Path
            public let kind: Kind
            public let purpose: Purpose
            public let provenance: Provenance
            public let digest: Digest
        }
    }
#endif
