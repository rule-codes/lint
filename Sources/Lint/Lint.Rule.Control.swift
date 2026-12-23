public import SwiftSyntax

extension Lint.Rule {
    public struct Control: Hashable, Sendable {
        public let id: ID
        public let source: Swift::String
        public let path: Lint.Source.Path
        public let expectation: Expectation
        public let applicability: Lint.Rule.Observation.Applicability
        public let license: Lint.Source.Index.License
        public let files: [Lint.Source.Path: Swift::String]
        public let documents: Swift::Set<Swift::String>
        public let packages: Swift::Set<Swift::String>

        @inlinable
        public init(
            id: ID,
            source: Swift::String,
            path: Lint.Source.Path,
            expectation: Expectation,
            applicability: Lint.Rule.Observation.Applicability = .applicable,
            license: Lint.Source.Index.License = .unread,
            files: [Lint.Source.Path: Swift::String] = [:],
            documents: Swift::Set<Swift::String> = [],
            packages: Swift::Set<Swift::String> = []
        ) {
            self.id = id
            self.source = source
            self.path = path
            self.expectation = expectation
            self.applicability = applicability
            self.license = license
            self.files = files
            self.documents = documents
            self.packages = packages
        }
    }
}

extension Lint.Rule.Control {
    public typealias ID = Tagged<Lint.Rule.Control, Swift::String>
}

extension Lint.Rule.Control {
    public func index(tree: SourceFileSyntax, parse: (Swift::String) -> SourceFileSyntax) -> Lint.Source.Index {
        var index = Lint.Source.Index.collect(from: tree, path: path)
        for (path, source) in files {
            index.merge(.collect(from: parse(source), path: path))
        }
        index.license = license
        index.documents = documents
        index.packages = packages
        index.manifest = files["Package.swift"]
        return index
    }
}
