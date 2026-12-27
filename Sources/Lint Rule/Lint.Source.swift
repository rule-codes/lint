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
            let named = Self.path(of: file)
            let place = path ?? named ?? "test.swift"
            var manager = Source.Manager()
            let id = manager.register(
                fileID: file.text,
                filePath: named ?? place,
                content: []
            )
            return Self.Parsed(
                file: manager.file(for: id),
                path: place,
                tree: tree,
                converter: converter,
                types: types,
                index: index
            )
        }

        private static func path(of file: Lint.Source.Name) -> Path::Path? {
            do throws(Path::Path.Error) {
                return try Path::Path(validating: file.text)
            } catch {
                return nil
            }
        }
    }
#endif
