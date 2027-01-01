#if Check
    public import Git
    internal import Git_JSON
    internal import JSON_Macros

    extension Lint.Check.Report.Commitment.Predicate {
        @Coded
        public struct Requirement: Equatable, Sendable {
            public let subject: Swift.String
            public let artifacts: [Git.Path]
            public let predicates: [Lint.Check.Rule.ID]

            public init(
                subject: Swift.String,
                artifacts: [Git.Path],
                predicates: [Lint.Check.Rule.ID]
            ) {
                self.subject = subject
                self.artifacts = artifacts.sorted()
                self.predicates = predicates.sorted {
                    ($0.engine.token, $0.token) < ($1.engine.token, $1.token)
                }
            }
        }
    }
#endif
