#if Check
    extension Lint.Check.Subject {
        public var binding: Binding {
            get throws(JSON.Error) {
                let bytes = try Self.serialize(self).serialize(keys: .sorted).utf8.map(Byte.init(_:))
                return .init(identity: identity, digest: NIST.FIPS.`180`.SHA256.digest(bytes))
            }
        }
    }
#endif
