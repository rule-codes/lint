#if Rule
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `typed throws cannot use self error` = Lint.Rule(
            .`typed throws cannot use self error`,
            default: .error
        ) { source in
            let visitor = ThrowsSelfErrorInTypedThrowsVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal final class ThrowsSelfErrorInTypedThrowsVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        override func visit(_ node: ThrowsClauseSyntax) -> SyntaxVisitorContinueKind {
            guard let typed = node.type else { return .visitChildren }
            guard isSelfError(typed) else { return .visitChildren }
            guard shouldFlag(Syntax(node)) else { return .visitChildren }
            matches.append(Lint.Rule.Site(typed))
            return .visitChildren
        }

        private func isSelfError(_ type: TypeSyntax) -> Swift::Bool {
            guard let member = type.as(MemberTypeSyntax.self),
                member.name.text == "Error",
                let base = member.baseType.as(IdentifierTypeSyntax.self),
                base.name.text == "Self"
            else { return false }
            return true
        }

        private func shouldFlag(_ node: Syntax) -> Swift::Bool {
            var current: Syntax? = node.parent
            while let parent = current {
                if let proto = parent.as(ProtocolDeclSyntax.self) {
                    return !declaresAssociatedError(proto)
                }
                if parent.is(StructDeclSyntax.self)
                    || parent.is(ClassDeclSyntax.self)
                    || parent.is(EnumDeclSyntax.self)
                    || parent.is(ActorDeclSyntax.self)
                    || parent.is(ExtensionDeclSyntax.self)
                {
                    return false
                }
                current = parent.parent
            }
            return false
        }

        private func declaresAssociatedError(_ proto: ProtocolDeclSyntax) -> Swift::Bool {
            for member in proto.memberBlock.members {
                if let associated = member.decl.as(AssociatedTypeDeclSyntax.self),
                    associated.name.text == "Error"
                {
                    return true
                }
            }
            return false
        }
    }
#endif
