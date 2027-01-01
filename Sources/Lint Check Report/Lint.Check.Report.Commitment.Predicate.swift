#if Check
    internal import JSON_Macros

    extension Lint.Check.Report.Commitment {
        @Coded
        public struct Predicate: Equatable, Sendable {
            public let id: Lint.Check.Rule.ID
            public let artifactKinds: [Lint.Check.Artifact.Kind]

            public init(
                id: Lint.Check.Rule.ID,
                artifactKinds: [Lint.Check.Artifact.Kind]
            ) {
                self.id = id
                self.artifactKinds = artifactKinds.sorted()
            }
        }
    }
#endif
