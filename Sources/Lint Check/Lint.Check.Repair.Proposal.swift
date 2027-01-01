#if Check
    extension Lint.Check.Repair {
        public struct Proposal: Sendable {
            public let edits: [Edit]
            public let refusals: [Lint.Check.Reason]

            public init(edits: [Edit], refusals: [Lint.Check.Reason] = []) {
                self.edits = edits
                self.refusals = refusals
            }
        }
    }
#endif
