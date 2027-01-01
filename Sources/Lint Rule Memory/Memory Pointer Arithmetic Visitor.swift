#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Scope
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `pointer advanced by` = Lint.Rule(.`pointer advanced by`) { source in
            if Lint.Brand.owned(Lint.Brand.vocabulary, in: source) { return [] }
            let path = source.file.name.id
            for excluded in ["Tests", "Experiments", "Examples"] {
                if path == excluded
                    || path.hasPrefix("\(excluded)/")
                    || path.contains("/\(excluded)/")
                {
                    return []
                }
            }
            return `Memory Pointer Arithmetic Visitor`.found(in: source.tree)
        }
    }

    internal enum `Memory Pointer Arithmetic Visitor` {
    }

    extension `Memory Pointer Arithmetic Visitor` {

        static func found(in tree: some SyntaxProtocol) -> [Lint.Rule.Site] {
            Lint.Syntax.collect(FunctionCallExprSyntax.self, in: tree).compactMap(site(for:))
        }

        private static func site(for node: FunctionCallExprSyntax) -> Lint.Rule.Site? {
            guard let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                member.declName.baseName.text == "advanced",
                node.arguments.count == 1,
                let argument = node.arguments.first,
                argument.label?.text == "by",
                isWithinUnsafeExpression(Syntax(node)),
                !hasAdjacentLastResortJustification(Syntax(node))
            else {
                return nil
            }
            return Lint.Rule.Site(member.declName.baseName)
        }

        private static func isWithinUnsafeExpression(_ node: Syntax) -> Bool {
            var current: Syntax? = node
            while let candidate = current, !isItem(candidate) {
                if candidate.is(UnsafeExprSyntax.self) { return true }
                current = candidate.parent
            }
            return false
        }

        private static func hasAdjacentLastResortJustification(_ node: Syntax) -> Bool {
            var current: Syntax? = node
            while let candidate = current, !isItem(candidate) { current = candidate.parent }
            return current.map { hasAdjacentJustificationComment($0.leadingTrivia) } == true
        }

        private static func isItem(_ node: Syntax) -> Bool { node.is(CodeBlockItemSyntax.self) || node.is(MemberBlockItemSyntax.self) }

        private static func hasAdjacentJustificationComment(_ trivia: Trivia) -> Bool {
            memoryTriviaHasAdjacentComment(trivia) { body in
                body.hasPrefix("SAFETY:") || body.hasPrefix("WHY:")
            }
        }
    }
#endif
