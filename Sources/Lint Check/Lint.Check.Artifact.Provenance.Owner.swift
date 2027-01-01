#if Check
    extension Lint.Check.Artifact.Provenance {
        public struct Owner: Hashable, Sendable {
            public let identity: Swift.String

            public init(_ identity: Swift.String) {
                self.identity = identity
            }
        }
    }

    extension Lint.Check.Artifact.Provenance.Owner: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
