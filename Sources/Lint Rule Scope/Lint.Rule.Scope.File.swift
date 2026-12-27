#if Rule
    public import Lint_Place
    internal import Byte
    public import File_System
    public import Lint

    private typealias FilePath = File.Path

    extension Lint.Rule.Scope {

        @frozen public enum File {}
    }

    extension Lint.Rule.Scope.File {

        public static let skipped: Swift::Set<Swift::String> = [
            ".build", ".git", ".swiftpm", ".claude", "node_modules", "checkouts", "DerivedData",
        ]

        public static func sources(under directory: File.Directory) -> [Swift::String] {
            sources(at: directory.path.string)
        }

        package static func sources(at root: Swift::String) -> [Swift::String] {
            var out: [Swift::String] = []
            for name in entries(at: root) {
                let child = root + "/" + name
                if isDirectory(child) {
                    guard !skipped.contains(name), !name.hasSuffix(".docc") else { continue }
                    out.append(contentsOf: sources(at: child))
                } else if isFile(child), name.hasSuffix(".swift") {
                    out.append(child)
                }
            }
            return out.sorted()
        }
    }

    extension Lint.Rule.Scope.File {

        public static func text(at raw: Swift::String) -> Swift::String? {
            do {
                let path = try FilePath(raw)
                return try File.System.Read.Full.read(from: path) { span -> Swift::String in
                    var bytes: [Swift::UInt8] = []
                    bytes.reserveCapacity(span.count)
                    for index in span.indices {
                        bytes.append(span[index].bitPattern)
                    }
                    return Swift::String(decoding: bytes, as: Swift::UTF8.self)
                }
            } catch {
                return nil
            }
        }

        public static func isDirectory(_ raw: Swift::String) -> Swift::Bool {
            do {
                let info = try File.System.Stat.info(at: try FilePath(raw))
                if case .directory = info.type { return true }
                return false
            } catch {
                return false
            }
        }

        public static func isFile(_ raw: Swift::String) -> Swift::Bool {
            do {
                let info = try File.System.Stat.info(at: try FilePath(raw))
                if case .regular = info.type { return true }
                return false
            } catch {
                return false
            }
        }

        public static func entries(in directory: File.Directory) -> [Swift::String] {
            entries(at: directory.path.string)
        }

        package static func entries(at raw: Swift::String) -> [Swift::String] {
            do {
                let listing = try File.Directory.Contents.list(at: try File.Directory(validating: raw))
                return listing.compactMap { Swift::String($0.name) }.sorted()
            } catch {
                return []
            }
        }
    }

    extension Lint.Rule.Scope.File {

        public static func isManifest(_ path: Path::Path) -> Swift::Bool {
            guard let name = path.portable.split(separator: "/", omittingEmptySubsequences: true).last else { return false }
            if name == "Package.swift" { return true }
            let prefix = "Package@swift-"
            let suffix = ".swift"
            return name.hasPrefix(prefix) && name.hasSuffix(suffix) && name.count > prefix.count + suffix.count
        }

        public static func root(of source: borrowing Lint.Source.Parsed) -> Swift::String? {
            let relative = source.path.portable
            let absolute = Swift::String(source.file.name.id.map { $0 == "\\" ? "/" : $0 })
            guard !relative.isEmpty, isAbsolute(absolute), absolute.hasSuffix("/" + relative) else {
                return nil
            }
            let root = Swift::String(absolute.dropLast(relative.count + 1))
            guard !root.isEmpty, isDirectory(root) else { return nil }
            return root
        }
    }

    extension Lint.Rule.Scope.File {

        package static func isAbsolute(_ absolute: Swift::String) -> Swift::Bool {
            if absolute.hasPrefix("/") { return true }
            let bytes = Swift::Array(absolute.utf8.prefix(3))
            guard bytes.count == 3, bytes[1] == Swift::UInt8(ascii: ":"), bytes[2] == Swift::UInt8(ascii: "/") else { return false }
            let letter = bytes[0] | 0x20
            return letter >= Swift::UInt8(ascii: "a") && letter <= Swift::UInt8(ascii: "z")
        }
    }
#endif
