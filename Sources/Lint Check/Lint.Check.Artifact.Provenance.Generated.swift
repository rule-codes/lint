#if Check
    internal import JSON_Macros
    internal import JSON_Version
    internal import Product_Macro
    public import Version

    extension Lint.Check.Artifact.Provenance {
        @Coded
        @Memberwise
        public struct Generated: Hashable, Sendable {
            public let owner: Lint.Check.Artifact.Provenance.Owner
            public let input: Swift.String
            public let revision: Version.Opaque
            public let digest: Lint.Check.Artifact.Digest
        }
    }
#endif
