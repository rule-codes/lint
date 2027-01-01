#if Check
    import Byte
    import Git
    extension Lint.Check {
        public enum Files {}
    }

    extension Lint.Check.Files {
        public static func digest(_ files: [Lint.Check.Repair.Staged.File]) -> Digest {
            var bytes: [Byte] = []
            for file in files.sorted(by: { $0.path < $1.path }) {
                bytes.append(contentsOf: file.path.description.utf8.map(Byte.init(_:)))
                bytes.append(Byte(0))
                bytes.append(contentsOf: digest(of: file.contents).utf8.map(Byte.init(_:)))
                bytes.append(Byte(10))
            }
            return .init(NIST.FIPS.`180`.SHA256.digest(bytes).hex)
        }

        static func digest(of contents: [Byte]) -> Swift.String {
            NIST.FIPS.`180`.SHA256.digest(contents).hex
        }
    }
#endif
