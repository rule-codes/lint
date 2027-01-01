#if Check
    import Product_Macro

    extension Lint.Check.Engine.Process {
        @Memberwise
        public struct Result: Sendable {
            public let status: Swift.Int32
            public let output: Swift.String
            public let diagnostics: Swift.String
        }
    }
#endif
