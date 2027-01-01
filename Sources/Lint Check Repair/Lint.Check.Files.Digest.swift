#if Check
    extension Lint.Check.Files {
        public struct Digest: Hashable, Sendable {
            public let hex: Swift.String

            public init(_ hex: Swift.String) { self.hex = hex }
        }
    }
#endif
