import Byte
import Lint
import Lint_Place
import SwiftParser
import SwiftSyntax

extension Lint.Source.Parsed {

    static func fixture(_ text: Swift.String, path: Path::Path = "Sources/Test/Test.swift") -> Self {
        let tree = Parser.parse(source: text)
        var manager = Source.Manager()
        let id = manager.register(fileID: "Test/Test.swift", filePath: "\(path.portable)", content: [Byte](utf8: text))
        return Self(
            file: manager.file(for: id),
            path: path,
            tree: tree,
            converter: SourceLocationConverter(fileName: path.portable, tree: tree)
        )
    }
}
