#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `enumerated with subscript` = Lint.Rule(.`enumerated with subscript`) { source in
            let visitor = IdiomEnumeratedSubscriptVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal func idiomLoopIndexName(_ pattern: PatternSyntax) -> Swift::String? {
        guard let tuple = pattern.as(TuplePatternSyntax.self) else { return nil }
        guard tuple.elements.count == 2 else { return nil }
        guard let first = tuple.elements.first?.pattern.as(IdentifierPatternSyntax.self) else {
            return nil
        }
        return first.identifier.text
    }

    internal func idiomNormalizedReceiverPath(_ expression: ExprSyntax) -> Swift::String? {
        if let reference = expression.as(DeclReferenceExprSyntax.self) {
            return reference.baseName.text
        }
        if let member = expression.as(MemberAccessExprSyntax.self) {
            guard let base = member.base else {
                return nil
            }
            if let baseReference = base.as(DeclReferenceExprSyntax.self),
                baseReference.baseName.text == "self"
            {
                return member.declName.baseName.text
            }
            guard let basePath = idiomNormalizedReceiverPath(base) else { return nil }
            return basePath + "." + member.declName.baseName.text
        }
        return nil
    }

    internal func idiomEnumeratedReceiverText(_ sequence: ExprSyntax) -> Swift::String? {
        guard let call = sequence.as(FunctionCallExprSyntax.self) else { return nil }
        guard let member = call.calledExpression.as(MemberAccessExprSyntax.self) else { return nil }
        guard member.declName.baseName.text == "enumerated" else { return nil }
        guard call.arguments.isEmpty else { return nil }
        guard let base = member.base else { return nil }
        return idiomNormalizedReceiverPath(base)
    }

    internal final class IdiomEnumeratedSubscriptVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        override func visit(_ node: ForStmtSyntax) -> SyntaxVisitorContinueKind {
            guard let indexName = idiomLoopIndexName(node.pattern) else { return .visitChildren }
            guard let receiverText = idiomEnumeratedReceiverText(node.sequence) else {
                return .visitChildren
            }
            let search = IdiomEnumeratedSubscriptBodySearch(
                indexName: indexName,
                receiverText: receiverText
            )
            search.walk(node.body)
            guard !search.hits.isEmpty else { return .visitChildren }
            matches.append(Lint.Rule.Site(node.forKeyword))
            return .visitChildren
        }
    }
#endif
