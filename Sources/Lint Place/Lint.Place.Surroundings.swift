extension Lint.Place {
    public struct Surroundings: Hashable, Sendable {
        public let files: [Swift::String: Swift::String]
        public let license: License
        public let documents: Swift::Set<Swift::String>
        public let packages: Swift::Set<Swift::String>
        public let onDisk: Swift::Bool

        public init(
            files: [Swift::String: Swift::String] = [:],
            license: License = .unread,
            documents: Swift::Set<Swift::String> = [],
            packages: Swift::Set<Swift::String> = [],
            onDisk: Swift::Bool = false
        ) {
            self.files = files
            self.license = license
            self.documents = documents
            self.packages = packages
            self.onDisk = onDisk
        }
    }
}
