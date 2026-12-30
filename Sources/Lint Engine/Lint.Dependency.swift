#if Runner
    public import Path
    internal import Version

    extension Lint {

        public struct Dependency: Swift.Sendable {}
    }

    extension Lint.Dependency {

        public static func package(path: Path::Path, products: [Swift.String]) -> Self {
            Self()
        }

        public static func package(
            url: Git.Remote.Location,
            _ versions: Swift.Range<Version>,
            products: [Swift.String]
        ) -> Self {
            Self()
        }

        public static func package(
            url: Git.Remote.Location,
            from version: Version,
            products: [Swift.String]
        ) -> Self {
            Self()
        }

        public static func package(
            url: Git.Remote.Location,
            branch: Git.Branch,
            products: [Swift.String]
        ) -> Self {
            Self()
        }
    }

    extension Lint.Dependency: Swift.Hashable {}
#endif
