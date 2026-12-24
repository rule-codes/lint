public import Lint_Place

#if Rule
    public import Lint
    internal import Lint_Rule_Definitions
    public import SwiftSyntax

    extension Lint.Rule {
        public static let `unchecked sendable categorization` = Lint.Rule(.`unchecked sendable categorization`) { source in
            let visitor = MemoryUncheckedSendableCategorizedVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    public final class MemoryUncheckedSendableCategorizedVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        private func hasUnsafeAttributeOnInherited(_ inherited: InheritedTypeSyntax) -> Bool {
            if let attributed = inherited.type.as(AttributedTypeSyntax.self) {
                for attribute in attributed.attributes {
                    guard let attr = attribute.as(AttributeSyntax.self) else { continue }
                    if attr.attributeName.trimmedDescription == "unsafe" {
                        return true
                    }
                }
            }
            return false
        }

        public static func hasUncheckedAttribute(_ inherited: InheritedTypeSyntax) -> Bool {
            if let attributed = inherited.type.as(AttributedTypeSyntax.self) {
                for attribute in attributed.attributes {
                    guard let attr = attribute.as(AttributeSyntax.self) else { continue }
                    if attr.attributeName.trimmedDescription == "unchecked" {
                        return true
                    }
                }
            }
            return false
        }

        public static func isSendableInherited(_ inherited: InheritedTypeSyntax) -> Bool {
            var current = inherited.type
            while let attributed = current.as(AttributedTypeSyntax.self) {
                current = attributed.baseType
            }
            if let identifier = current.as(IdentifierTypeSyntax.self) {
                return identifier.name.text == "Sendable"
            }
            if let member = current.as(MemberTypeSyntax.self) {
                return member.name.text == "Sendable"
            }
            return false
        }

        private func check(_ inheritanceClause: InheritanceClauseSyntax?) {
            guard let inheritanceClause else { return }
            for inherited in inheritanceClause.inheritedTypes {
                guard Self.isSendableInherited(inherited) else { continue }
                guard Self.hasUncheckedAttribute(inherited) else { continue }

                guard hasUnsafeAttributeOnInherited(inherited) else { continue }
                matches.append(Lint.Rule.Site(inherited))
            }
        }

        override public func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override public func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override public func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override public func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
        override public func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.inheritanceClause)
            return .visitChildren
        }
    }
#endif
