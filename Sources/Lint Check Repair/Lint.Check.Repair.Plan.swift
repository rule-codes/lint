#if Check
    import Product_Macro

    extension Lint.Check.Repair {
        @Memberwise
        public struct Plan: Sendable {
            public let subject: Lint.Check.Subject.Binding
            public let profile: Lint.Check.Profile.Digest
            public let sources: Lint.Check.Files.Digest
            public let operations: [Lint.Check.Repair.Operation]
            public let refusals: [Lint.Check.Repair.Refusal]
            public let postconditions: [Lint.Check.Repair.Postcondition]
        }
    }
#endif
