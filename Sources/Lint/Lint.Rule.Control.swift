public import Lint_Place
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
        public let repository: Lint.Place.Repository?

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
            packages: Swift::Set<Swift::String> = [],
            repository: Lint.Place.Repository? = nil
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
            self.repository = repository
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
        index.repository = repository
        return index
    }
}

extension Lint.Rule.Control {
    init(_ example: Guidance.Rule<Lint.Place>.Example, of rule: Swift::String) {
        let expectation: Expectation =
            switch example.outcome {
            case .breach(let count): .findings(Int(bitPattern: count))
            case .passes, .outside, .missed: .clean
            }
        self.init(
            id: ID("\(rule) \(example.name)"),
            source: example.source,
            path: Lint.Source.Path(example.place.path),
            expectation: expectation,
            applicability: example.outcome == .outside ? .inapplicable : .applicable,
            license: example.place.surroundings.license,
            files: Dictionary(
                uniqueKeysWithValues: example.place.surroundings.files.map { (Lint.Source.Path($0.key), $0.value) }
            ),
            documents: example.place.surroundings.documents,
            packages: example.place.surroundings.packages,
            repository: example.place.repository
        )
    }
}
