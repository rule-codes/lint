internal import Cardinal
public import Lint_Place
public import SwiftSyntax
internal import Text

extension Lint.Source {

    public struct Parsed: ~Copyable, Sendable {

        public let file: Source.File

        public let path: Path::Path

        public let tree: SourceFileSyntax

        public let converter: SourceLocationConverter

        public let types: Swift::Set<Swift::String>

        public let index: Lint.Source.Index

        public let place: Lint.Place

        @inlinable
        public init(
            file: Source.File,
            path: Path::Path,
            tree: SourceFileSyntax,
            converter: SourceLocationConverter,
            types: Swift::Set<Swift::String> = [],
            index: Lint.Source.Index = .init()
        ) {
            self.file = file
            self.path = path
            self.tree = tree
            self.converter = converter
            self.types = types
            self.index = index
            self.place = Lint.Place(
                path,
                imports: Lint.Source.imports(in: tree.statements),
                in: index.repository,
                beside: Lint.Place.Surroundings(
                    license: index.license,
                    documents: index.documents,
                    packages: index.packages
                )
            )
        }
    }
}

extension Lint.Source.Parsed {

    internal borrowing func visibility(at location: Source.Location) -> Lint.Visibility {
        guard let position = absolutePosition(for: location) else {
            return .internal
        }
        guard let node = deepestNode(containing: position) else {
            return .internal
        }
        return Lint.Visibility.effective(of: node)
    }

    private borrowing func absolutePosition(for location: Source.Location) -> AbsolutePosition? {

        guard location.line >= 1, location.column >= 1 else { return nil }
        let lineStarts = converter.sourceLines
        guard location.line.underlying <= UInt(lineStarts.count) else { return nil }

        return converter.position(
            ofLine: Int(location.line.underlying),
            column: Int(bitPattern: location.column)
        )
    }

    private borrowing func deepestNode(containing position: AbsolutePosition) -> Syntax? {
        let root = Syntax(tree)
        guard root.positionAfterSkippingLeadingTrivia <= position,
            position < root.endPosition
        else {
            return nil
        }
        var best: Syntax = root
        var cursor: Syntax = root

        while true {
            var descended = false
            for child in cursor.children(viewMode: .sourceAccurate) {
                if child.positionAfterSkippingLeadingTrivia <= position,
                    position < child.endPosition
                {
                    cursor = child
                    best = child
                    descended = true
                    break
                }
            }
            if !descended { break }
        }
        return best
    }
}

extension Lint.Source.Parsed {
    borrowing func located(in repository: Lint.Place.Repository) -> Self {
        var index = self.index
        index.repository = index.repository ?? repository
        return Self(file: file, path: path, tree: tree, converter: converter, types: types, index: index)
    }
}
