#if Check
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check.Rule {
        @Coded
        @Memberwise
        public struct Observation: Hashable, Sendable {
            public let file: Swift.String
            public let rule: ID
            public let applicable: Swift.Bool
            public let coverage: Coverage
        }
    }
#endif
