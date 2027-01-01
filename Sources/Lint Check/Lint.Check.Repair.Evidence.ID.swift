#if Check
    import Product_Macro

    extension Lint.Check.Repair.Evidence {
        @Memberwise
        public struct ID: Hashable, Sendable {
            public let file: Swift.String
            public let rule: Lint.Check.Rule.ID
        }
    }

    extension Lint.Check.Repair.Evidence {
        public var id: ID { .init(file: file, rule: rule) }
    }
#endif
