#if Check
    import Product_Macro

    extension Lint.Check {
        @Memberwise
        public struct Finding: Hashable, Sendable {
            public let rule: Lint.Check.Rule.ID
            public let diagnostic: Diagnostic.Record
            public let repair: Repair.Capability
        }
    }

    extension Lint.Check.Finding {
        public var demoted: Self {
            .init(
                rule: rule,
                diagnostic: .init(
                    location: diagnostic.location,
                    severity: .warning,
                    identifier: diagnostic.identifier,
                    message: diagnostic.message
                ),
                repair: repair
            )
        }
    }
#endif
