#if Check
    internal import JSON_Macros

    extension Lint.Check.Report.Commitment {
        @Coded
        public struct Engine: Equatable, Sendable {
            public let id: Lint.Check.Engine.ID
            public let artifactKinds: [Lint.Check.Artifact.Kind]
            public let controlPolicy: Controls

            public init(
                id: Lint.Check.Engine.ID,
                artifactKinds: [Lint.Check.Artifact.Kind],
                controlPolicy: Controls = .required
            ) {
                self.id = id
                self.artifactKinds = artifactKinds.sorted()
                self.controlPolicy = controlPolicy
            }
        }
    }
#endif
