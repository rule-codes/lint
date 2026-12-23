extension Lint.Place {
    public struct Repository: Hashable, Sendable {
        public let name: Swift::String
        public let kind: Swift::String
        public let namespaces: Swift::Set<Swift::String>?
        public let neighbours: Swift::Set<Swift::String>

        public init(
            _ name: Swift::String,
            kind: Swift::String,
            namespaces: Swift::Set<Swift::String>? = nil,
            neighbours: Swift::Set<Swift::String> = []
        ) {
            self.name = name
            self.kind = kind
            self.namespaces = namespaces
            self.neighbours = neighbours
        }
    }
}
