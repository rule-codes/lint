#if Check
    import Product_Macro

    extension Lint.Check.Repair.Transaction {
        @Memberwise
        public struct Member: Sendable {
            public let plan: Lint.Check.Repair.Plan
            public let subject: Lint.Check.Subject.Binding
            public let profile: Lint.Check.Profile.Digest
            public let sources: Lint.Check.Files.Digest
            public let files: Lint.Check.Repair.Disk
        }
    }
#endif
