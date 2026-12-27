#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    public import SwiftSyntax

    extension Lint.Rule {

        public static let comment = Lint.Rule(
            .`comment`,
            observe: Lint.Rule.measured { source, severity in
                Lint.Rule.Comment.findings(
                    in: source.tree,
                    file: source.file,
                    converter: source.converter,
                    severity: severity
                )
            }
        )
    }

    extension Lint.Rule {

        public enum Comment {}
    }

    extension Lint.Rule.Comment {

        internal static let message: Swift::String =
            "[comment] swift-linter-rules cd45d05: Swift carries no comments, `///` and `/* */` included; a name says what, a type or a test "
            + "whose name states it says why, an issue link in a name records a workaround, and history is dropped. "
            + "Admitted: `// swift-linter:` directives and the one `// REASON:` line directly under one."

        internal static let tools: Swift::String = "// swift-tools-version:"

        internal static func findings(
            in tree: SourceFileSyntax,
            file: Source.File,
            converter: SourceLocationConverter,
            severity: Diagnostic.Severity
        ) -> [Diagnostic.Record] {
            tree.tokens(viewMode: .sourceAccurate).flatMap { token in
                Self.offsets(in: token.leadingTrivia, from: token.position)
                    + Self.offsets(in: token.trailingTrivia, from: token.endPositionBeforeTrailingTrivia)
            }
            .map { position in
                let location = converter.location(for: position)
                return Diagnostic.Record(
                    location: Source.Location(
                        fileID: file.name.id,
                        filePath: file.name.path,
                        line: Text.Line.Number(location.line.magnitude),
                        column: Text.Line.Column(_unchecked: Cardinal(location.column.magnitude))
                    ),
                    severity: severity,
                    identifier: "comment",
                    message: Self.message
                )
            }
        }

        internal static func offsets(in trivia: Trivia, from start: AbsolutePosition) -> [AbsolutePosition] {
            let pieces = Swift::Array(trivia)
            let admitted = Self.admitted(pieces)
            var position = start
            var offsets: [AbsolutePosition] = []
            for (index, piece) in pieces.enumerated() {
                defer { position = position.advanced(by: piece.sourceLength.utf8Length) }
                guard Self.isComment(piece), !admitted.contains(index) else { continue }
                offsets.append(position)
            }
            return offsets
        }

        internal static func isComment(_ piece: TriviaPiece) -> Swift::Bool {
            switch piece {
            case .lineComment, .docLineComment, .blockComment, .docBlockComment: true
            default: false
            }
        }

        internal static func admitted(_ pieces: [TriviaPiece]) -> Swift::Set<Swift::Int> {
            var admitted: Swift::Set<Swift::Int> = []
            for (index, piece) in pieces.enumerated() {
                guard case .lineComment(let text) = piece else { continue }
                if text.hasPrefix("// swift-linter:") || text.hasPrefix(Self.tools) {
                    admitted.insert(index)
                    continue
                }
                guard text.hasPrefix("// REASON:"),
                    case .lineComment(let prior)? = Self.preceding(pieces, before: index).last,
                    prior.hasPrefix("// swift-linter:disable:")
                else { continue }
                admitted.insert(index)
            }
            return admitted
        }

        public static func line(_ pieces: [TriviaPiece], before index: Swift::Int) -> Swift::Int? {
            Self.preceding(pieces, before: index).indices.last
        }

        internal static func preceding(_ pieces: [TriviaPiece], before index: Swift::Int) -> Swift::ArraySlice<TriviaPiece> {
            let above = Self.withoutIndentation(pieces.prefix(Swift::max(0, index)))
            switch above.last {
            case .newlines(1), .carriageReturnLineFeeds(1): return Self.withoutIndentation(above.dropLast())
            default: return []
            }
        }

        internal static func withoutIndentation(_ pieces: Swift::ArraySlice<TriviaPiece>) -> Swift::ArraySlice<TriviaPiece> {
            var rest = pieces
            while let last = rest.last, Self.isSpaceOrTab(last) { rest = rest.dropLast() }
            return rest
        }

        internal static func isSpaceOrTab(_ piece: TriviaPiece) -> Swift::Bool {
            switch piece {
            case .spaces, .tabs: true
            default: false
            }
        }
    }
#endif
