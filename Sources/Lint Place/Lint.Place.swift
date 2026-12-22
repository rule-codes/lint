extension Lint {
    public struct Place: Hashable, Sendable {
        public let path: Swift::String
        public let imports: Swift::Set<Swift::String>

        public init(_ path: Swift::String, imports: Swift::Set<Swift::String> = []) {
            self.path = path
            self.imports = imports
        }
    }
}

extension Lint.Place {
    private var directories: Swift::ArraySlice<Swift::Substring> {
        path.split(separator: "/", omittingEmptySubsequences: true).dropLast()
    }

    public var directory: Swift::String? { directories.first.map { Swift::String($0) } }

    public var target: Swift::String? {
        guard let anchor = directories.firstIndex(where: { $0 == "Sources" || $0 == "Tests" }) else { return nil }
        let target = directories.index(after: anchor)
        guard target < directories.endIndex else { return nil }
        return Swift::String(directories[target])
    }
}
