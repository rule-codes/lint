#if Rule
    public import Lint_Place
    internal import File_System_Test_Support
    public import Lint_Rule

    extension Lint.Source {

        public struct Fixture: ~Copyable {

            public let root: Swift::String

            public let files: [Swift::String: Swift::String]

            public init(files: [Swift::String: Swift::String]) throws(Failure) {
                let root = try Self.temporary(prefix: "linter-rules-fixture-")
                for (relative, content) in files {
                    do throws(Failure) {
                        try Self.write(content, to: root + "/" + relative)
                    } catch {
                        Self.remove(root)
                        throw error
                    }
                }
                self.root = root
                self.files = files
            }

            deinit {
                Self.remove(root)
            }
        }
    }

    extension Lint.Source.Fixture {

        public struct Failure: Swift::Error {
            public let reason: Swift::String

            public init(reason: Swift::String) {
                self.reason = reason
            }
        }

        public func parsed(_ relative: Swift::String) -> Lint.Source.Parsed {
            Lint.Source.parsed(
                from: files[relative] ?? "",
                file: Lint.Source.Name(root + "/" + relative),
                path: Path::Path(stringLiteral: relative)
            )
        }
    }

    extension Lint.Source.Fixture {

        public static func temporary(prefix: Swift::String) throws(Failure) -> Swift::String {
            var random = Swift::SystemRandomNumberGenerator()
            do {
                let path = try File.Path.Temporary.deterministic(prefix: prefix, key: "\(random.next())", suffix: "")
                return Swift::String(path.string.map { $0 == "\\" ? "/" : $0 })
            } catch {
                throw Failure(reason: "no temporary directory: \(error)")
            }
        }

        public static func write(_ content: Swift::String, to raw: Swift::String) throws(Failure) {
            let path: File.Path
            do {
                path = try File.Path(raw)
            } catch {
                throw Failure(reason: "invalid path: \(raw)")
            }
            let bytes = [Byte](utf8: content)
            do {
                try File.System.Write.Atomic.write(bytes.span, to: path, intermediates: true ? .created : .required)
            } catch {
                throw Failure(reason: "write failed: \(raw): \(error)")
            }
        }

        public static func remove(_ raw: Swift::String) {
            do {
                try File.System.Delete.delete(at: try File.Path(raw), contents: true ? .deleted : .kept)
            } catch {
                return
            }
        }
    }
#endif
