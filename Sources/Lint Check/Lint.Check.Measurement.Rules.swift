#if Check
    import Product_Macro

    extension Lint.Check.Measurement {
        @Memberwise
        public struct Rules: Sendable {
            public let active: [Lint.Check.Rule.ID]
            public let applicable: [Lint.Check.Rule.ID]
        }
    }
#endif
