#if Check
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check.Rule {
        @Coded
        @Memberwise
        public struct ID: Hashable, Sendable {
            public let engine: Lint.Check.Engine.ID
            public let token: Swift.String
        }
    }
#endif
