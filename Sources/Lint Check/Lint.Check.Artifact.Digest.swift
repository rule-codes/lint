#if Check
    extension Lint.Check.Artifact {
        public struct Digest: Hashable, Sendable {
            public let hex: Swift.String

            public init(_ hex: Swift.String) {
                self.hex = hex
            }
        }
    }

    extension Lint.Check.Artifact.Digest: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
