#if Runner
    internal import Version

    extension Lint.Dependency {

        public struct Version: Swift.Comparable, Swift.ExpressibleByStringLiteral {
            internal let text: Swift.String

            public init(stringLiteral value: Swift.String) {
                self.text = value
            }
        }
    }

    extension Lint.Dependency.Version {
        public static func < (lhs: Self, rhs: Self) -> Swift.Bool {
            guard
                let lower = Version::Version.Semantic(parsing: lhs.text),
                let upper = Version::Version.Semantic(parsing: rhs.text)
            else { return lhs.text < rhs.text }
            return lower < upper
        }
    }

    extension Lint.Dependency.Version: Swift.Hashable {}

    extension Lint.Dependency.Version: Swift.Sendable {}
#endif
