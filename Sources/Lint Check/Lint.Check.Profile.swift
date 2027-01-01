#if Check
    public import Version

    extension Lint.Check {
        public struct Profile: Equatable, Sendable {

            public let revision: Version.Opaque
            public let engines: [Engine]

            public init(revision: Version.Opaque, engines: [Engine]) {
                self.revision = revision
                self.engines = engines.sorted { $0.id.token < $1.id.token }
            }
        }
    }

    extension Lint.Check.Profile {
        public static let schema = 2

        public var digest: Digest {
            get throws(JSON.Error) {
                let bytes = try Self.serialize(self).serialize(keys: .sorted).utf8.map(Byte.init(_:))
                return Digest(NIST.FIPS.`180`.SHA256.digest(bytes).hex)
            }
        }
    }

    extension Lint.Check.Profile: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
