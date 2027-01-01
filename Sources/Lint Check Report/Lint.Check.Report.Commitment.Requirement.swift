#if Check
    public import Git
    internal import Git_JSON
    internal import JSON_Macros

    extension Lint.Check.Report.Commitment {
        @Coded
        public struct Requirement: Equatable, Sendable {
            public let subject: Swift.String
            public let engine: Lint.Check.Engine.ID
            public let artifacts: [Git.Path]
            public let rules: [Lint.Check.Rule.ID]

            public init(
                subject: Swift.String,
                engine: Lint.Check.Engine.ID,
                artifacts: [Git.Path],
                rules: [Lint.Check.Rule.ID]
            ) {
                self.subject = subject
                self.engine = engine
                self.artifacts = artifacts.sorted()
                self.rules = rules.sorted { ($0.engine.token, $0.token) < ($1.engine.token, $1.token) }
            }
        }
    }
#endif
