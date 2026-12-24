#if Rule
    public import Lint_Place
    public import Lint
    internal import Path
    internal import SwiftParser
    internal import SwiftSyntax

    extension Lint.Source {

        public static func parsed(
            from source: Swift::String,
            file: Lint.Source.Name = "test.swift",
            path: Path::Path? = nil,
            types: Swift::Set<Swift::String> = [],
            index: Lint.Source.Index? = nil
        ) -> Lint.Source.Parsed {
            let tree = Parser.parse(source: source)
            return Self.parsed(
                tree,
                file: file,
                path: path,
                types: types,
                index: index ?? .collect(from: tree)
            )
        }

        internal static func parsed(
            _ tree: SourceFileSyntax,
            file: Lint.Source.Name,
            path: Path::Path?,
            types: Swift::Set<Swift::String>,
            index: Lint.Source.Index
        ) -> Lint.Source.Parsed {
            let converter = SourceLocationConverter(fileName: file.text, tree: tree)
            var manager = Source.Manager()
            let id = manager.register(
                fileID: file.text,
                filePath: Path::Path(stringLiteral: file.text),
                content: []
            )
            return Self.Parsed(
                file: manager.file(for: id),
                path: path ?? Path::Path(stringLiteral: file.text),
                tree: tree,
                converter: converter,
                types: types,
                index: index
            )
        }
    }
#endif
