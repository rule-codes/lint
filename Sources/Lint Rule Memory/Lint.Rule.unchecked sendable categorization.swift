#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `unchecked sendable categorization` = Lint.Rule(.`unchecked sendable categorization`) { source in
            let visitor = MemoryUncheckedSendableCategorizedVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal final class MemoryUncheckedSendableCategorizedVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        private func isUnsafe(_ inherited: InheritedTypeSyntax) -> Bool {
            inherited.type.as(AttributedTypeSyntax.self)?.attributes.contains { attribute in
                attribute.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "unsafe"
            } == true
        }

        private func check(_ inheritanceClause: InheritanceClauseSyntax?) {
            guard let inheritanceClause else { return }
            for inherited in inheritanceClause.inheritedTypes
            where Lint.Syntax.isSendable(inherited) && Lint.Syntax.isUnchecked(inherited) && isUnsafe(inherited) {
                matches.append(Lint.Rule.Site(inherited))
            }
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
    }
#endif
