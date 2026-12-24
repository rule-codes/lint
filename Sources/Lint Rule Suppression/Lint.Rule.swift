#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {

        public static let `malformed suppression directive` = Lint.Rule(.`malformed suppression directive`) { source in
            malformed(tree: source.tree)
        }
    }

    private let malformedSuppressionDisableNextPrefix = "// swift-linter:disable:next "
    private let malformedSuppressionDisableLinePrefix = "// swift-linter:disable:line "

    internal func malformed(tree: SourceFileSyntax) -> [Lint.Rule.Site] {
        var matches: [Lint.Rule.Site] = []
        for token in tree.tokens(viewMode: .sourceAccurate) {
            scanTriviaForMalformedDirectives(token.leadingTrivia, tokenStartPosition: token.position, into: &matches)
            scanTriviaForMalformedDirectives(
                token.trailingTrivia,
                tokenStartPosition: token.endPositionBeforeTrailingTrivia,
                into: &matches
            )
        }
        return matches
    }

    private func scanTriviaForMalformedDirectives(
        _ trivia: Trivia,
        tokenStartPosition: AbsolutePosition,
        into matches: inout [Lint.Rule.Site]
    ) {
        var cursor = tokenStartPosition
        for piece in trivia {
            let pieceStart = cursor
            let pieceLength = piece.sourceLength
            defer { cursor = cursor.advanced(by: pieceLength.utf8Length) }

            guard case .lineComment(let text) = piece else { continue }
            guard isMalformedDirective(text) else { continue }

            matches.append(Lint.Rule.Site(at: pieceStart))
        }
    }

    internal func isMalformedDirective(_ text: Swift::String) -> Swift::Bool {
        guard text.hasPrefix("//") else { return false }
        var rest = text.dropFirst(2)
        while let first = rest.first, first == " " { rest = rest.dropFirst() }
        guard rest.hasPrefix("swift-linter:") else { return false }

        for prefix in [malformedSuppressionDisableNextPrefix, malformedSuppressionDisableLinePrefix]
        where text.hasPrefix(prefix) {
            let suffix = text.dropFirst(prefix.count)

            if suffix.contains(where: { !$0.isWhitespace }) { return false }
        }
        return true
    }
#endif
