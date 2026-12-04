public import SwiftSyntax

extension Lint.Rule {
    public struct Control: Hashable, Sendable {
        public let id: ID
        public let source: Swift::String
        public let path: Lint.Source.Path
        public let expectation: Expectation
        public let applicability: Lint.Rule.Observation.Applicability
        public let license: Lint.Source.Index.License
        /// Sibling package files, by package-relative path, whose package facts the control's
        /// source is observed with: a rule that reads the manifest and the sources together
        /// is controlled by a manifest `source` plus the source files here.
        public let files: [Swift::String: Swift::String]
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
            files: [Swift::String: Swift::String] = [:],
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
    /// The index a rule observes this control with: the facts of the control's source, given parsed as `tree`, and of
    /// each sibling file in `files`, parsed by `parse`, with the control's license, documents and nested package
    /// folders. A linter run and a rule's tests both evaluate a control with this index, so a fact a control gains
    /// reaches both.
    public func index(tree: SourceFileSyntax, parse: (Swift::String) -> SourceFileSyntax) -> Lint.Source.Index {
        var index = Lint.Source.Index.collect(from: tree, path: path.underlying)
        for (path, source) in files {
            index.merge(.collect(from: parse(source), path: path))
        }
        index.license = license
        index.documents = documents
        index.packages = packages
        return index
    }
}
