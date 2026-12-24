#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `mock factory zero collision` = Lint.Rule(.`mock factory zero collision`) { source in
            guard source.file.name.id.contains("/Tests/") else { return [] }
            let visitor = TestingMockFactoryZeroCollisionVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal final class TestingMockFactoryZeroCollisionVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        private func isUnsafeBitCast(_ expr: ExprSyntax) -> Swift::Bool {
            if let identifier = expr.as(DeclReferenceExprSyntax.self) {
                return identifier.baseName.text == "unsafeBitCast"
            }
            return false
        }

        private func firstArgumentLooksRaw(_ argument: LabeledExprSyntax) -> Swift::Bool {
            let text = argument.expression.trimmedDescription
            if text.contains("&+") || text.contains("+ 1") || text.contains(" + ") {
                return false
            }
            return true
        }

        private func firstArgumentLooksLikeIntegerTag(_ argument: LabeledExprSyntax) -> Swift::Bool {
            if argument.expression.is(AsExprSyntax.self) {
                return false
            }

            if let sequence = argument.expression.as(SequenceExprSyntax.self),
                sequence.elements.contains(where: { $0.is(UnresolvedAsExprSyntax.self) })
            {
                return false
            }

            if argument.expression.as(DeclReferenceExprSyntax.self)?.baseName.tokenKind == .keyword(.self) {
                return false
            }

            if argument.expression.is(MemberAccessExprSyntax.self) {
                return false
            }
            return true
        }

        private static let integerTypeNames: Swift::Set<Swift::String> = [
            "Int", "UInt", "Int8", "UInt8", "Int16", "UInt16", "Int32", "UInt32", "Int64", "UInt64",
        ]

        private func targetIsIntegerType(_ node: FunctionCallExprSyntax) -> Swift::Bool {
            guard let target = node.arguments.first(where: { $0.label?.text == "to" }),
                let metatype = target.expression.as(MemberAccessExprSyntax.self),
                metatype.declName.baseName.tokenKind == .keyword(.self),
                let base = metatype.base?.as(DeclReferenceExprSyntax.self)
            else { return false }
            return Self.integerTypeNames.contains(base.baseName.text)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            guard isUnsafeBitCast(node.calledExpression) else { return .visitChildren }
            guard let firstArgument = node.arguments.first else { return .visitChildren }
            guard firstArgumentLooksRaw(firstArgument) else { return .visitChildren }
            guard firstArgumentLooksLikeIntegerTag(firstArgument) else { return .visitChildren }
            guard !targetIsIntegerType(node) else { return .visitChildren }
            matches.append(Lint.Rule.Site(node))
            return .visitChildren
        }
    }
#endif
