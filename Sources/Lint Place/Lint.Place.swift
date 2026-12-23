public import Tagged

extension Lint {
    public struct Place: Hashable, Sendable {
        public let path: Lint.Source.Path
        public let imports: Swift::Set<Swift::String>
        public let repository: Repository?
        public let surroundings: Surroundings

        public init(
            _ path: Lint.Source.Path,
            imports: Swift::Set<Swift::String> = [],
            in repository: Repository? = nil,
            beside surroundings: Surroundings = Surroundings()
        ) {
            self.path = path
            self.imports = imports
            self.repository = repository
            self.surroundings = surroundings
        }
    }
}

extension Lint.Place {
    var directories: Swift::ArraySlice<Swift::Substring> {
        path.underlying.split(separator: "/", omittingEmptySubsequences: true).dropLast()
    }

    public var target: Swift::String? {
        guard let anchor = directories.firstIndex(where: { $0 == "Sources" || $0 == "Tests" }) else { return nil }
        let target = directories.index(after: anchor)
        guard target < directories.endIndex else { return nil }
        return Swift::String(directories[target])
    }
}
