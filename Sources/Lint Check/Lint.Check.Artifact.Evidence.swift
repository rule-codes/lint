#if Check
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check.Artifact {
        @Coded
        @Memberwise
        public struct Evidence: Sendable {
            public let subject: Swift.String
            public let artifact: Lint.Check.Artifact
            public let predicate: Lint.Check.Rule.ID
            public let actual: Lint.Check.Artifact.Identity
            public let expected: Lint.Check.Artifact.Identity
            public let verdict: Lint.Check.Artifact.Verdict
        }
    }
#endif
