#if Runner
    internal import Version

    extension Lint {

        public struct Dependency: Swift.Sendable {}
    }

    extension Lint.Dependency {

        public static func package(path: Swift.String, products: [Swift.String]) -> Self {
            Self()
        }

        public static func package(
            url: Swift.String,
            _ versions: Swift.Range<Version>,
            products: [Swift.String]
        ) -> Self {
            Self()
        }

        public static func package(
            url: Swift.String,
            from version: Version,
            products: [Swift.String]
        ) -> Self {
            Self()
        }

        public static func package(
            url: Swift.String,
            branch: Swift.String,
            products: [Swift.String]
        ) -> Self {
            Self()
        }
    }
#endif
