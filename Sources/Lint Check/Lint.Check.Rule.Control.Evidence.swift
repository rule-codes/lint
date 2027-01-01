#if Check
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check.Rule.Control {
        @Coded
        @Memberwise
        public struct Evidence: Sendable {
            public let identity: Swift.String
            public let rule: Lint.Check.Rule.ID
            public let expectation: Lint.Rule.Control.Expectation
            public let actualFindings: Swift.Int
            public let verdict: Lint.Check.Artifact.Verdict
        }
    }
#endif
