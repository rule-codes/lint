#if Check
    extension Lint.Check.Engine {
        public struct Driver: Sendable {
            public let id: ID
            public let measure: @Sendable (Lint.Check.Subject, Lint.Check.Profile.Engine) async -> Lint.Check.Measurement
            public let repair: @Sendable (Lint.Check.Subject, Lint.Check.Profile.Engine) async -> Lint.Check.Repair.Proposal

            public init(
                id: ID,
                measure:
                    @escaping @Sendable (
                        Lint.Check.Subject,
                        Lint.Check.Profile.Engine
                    ) async -> Lint.Check.Measurement,
                repair:
                    @escaping @Sendable (
                        Lint.Check.Subject,
                        Lint.Check.Profile.Engine
                    ) async -> Lint.Check.Repair.Proposal
            ) {
                self.id = id
                self.measure = measure
                self.repair = repair
            }
        }
    }
#endif
