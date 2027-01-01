#if Check
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check.Artifact.Purpose {
        @Coded
        @Memberwise
        public struct Control: Hashable, Sendable {
            public let identity: Swift.String
            public let predicate: Lint.Check.Rule.ID
            public let expectation: Lint.Rule.Control.Expectation
        }
    }
#endif
