#if Check
    public import Git
    internal import JSON_Macros

    extension Lint.Check {
        @Coded
        public struct Subject: Hashable, Sendable {
            public let identity: Swift.String
            public let root: Swift.String
            public let artifacts: [Artifact]

            public init(identity: Swift.String, root: Swift.String, artifacts: [Artifact]) {
                self.identity = identity
                self.root = root
                self.artifacts = artifacts.sorted { $0.path < $1.path }
            }
        }
    }

    extension Lint.Check.Subject {

        public var governed: Self {
            .init(
                identity: identity,
                root: root,
                artifacts: artifacts.filter {
                    if case .control = $0.purpose { return false }
                    return true
                }
            )
        }

        public func paths(of kind: Lint.Check.Artifact.Kind) -> [Git.Path] {
            artifacts.filter { $0.kind == kind }.map { $0.path }
        }
    }
#endif
