#if Rule
    internal import Byte
    public import Lint
    internal import SwiftParser
    internal import SwiftSyntax

    extension Lint.Source {

        public static func parsed(
            from source: Swift::String,
            file: Lint.Source.Name = "test.swift",
            path: Lint.Source.Path? = nil,
            types: Swift::Set<Swift::String> = [],
            index: Lint.Source.Index? = nil
        ) -> Lint.Source.Parsed {
            let tree = Parser.parse(source: source)
            let converter = SourceLocationConverter(fileName: file.text, tree: tree)
            var manager = Source.Manager()
            let id = manager.register(
                fileID: file.text,
                filePath: file.text,
                content: [Byte](utf8: source)
            )
            return Self.Parsed(
                file: manager.file(for: id),
                path: path ?? Self.Path(file.text),
                tree: tree,
                converter: converter,
                types: types,
                index: index ?? .collect(from: tree)
            )
        }
    }
#endif
