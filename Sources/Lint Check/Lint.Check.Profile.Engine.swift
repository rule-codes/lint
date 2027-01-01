#if Check
    public import JSON

    extension Lint.Check.Profile {
        public struct Engine: Equatable, Sendable {
            public let id: Lint.Check.Engine.ID
            public let executable: Swift.String
            public let tool: Digest
            public let configuration: Configuration
            public let environment: [Swift.String: Swift.String]
            public let artifactKinds: [Lint.Check.Artifact.Kind]
            public let rules: [Lint.Check.Rule.ID]

            public init(
                id: Lint.Check.Engine.ID,
                executable: Swift.String,
                tool: Digest,
                environment: [Swift.String: Swift.String] = [:],
                artifactKinds: [Lint.Check.Artifact.Kind],
                rules: [Lint.Check.Rule.ID],
                configuration: Configuration
            ) {
                self.id = id
                self.executable = executable
                self.tool = tool
                self.configuration = configuration
                self.environment = environment
                self.artifactKinds = artifactKinds.sorted()
                self.rules = rules.sorted {
                    ($0.engine.token, $0.token) < ($1.engine.token, $1.token)
                }
            }
        }
    }

    extension Lint.Check.Profile.Engine: JSON.Coded {
        public static var coder: Coder { Coder() }
    }
#endif
