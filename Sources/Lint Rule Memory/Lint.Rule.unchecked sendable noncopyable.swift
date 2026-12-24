#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `unchecked sendable noncopyable` = Lint.Rule(.`unchecked sendable noncopyable`) { source in
            let visitor = MemoryUnnecessaryUncheckedSendableNoncopyableVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal final class MemoryUnnecessaryUncheckedSendableNoncopyableVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        private func suppressesCopyable(_ inheritanceClause: InheritanceClauseSyntax) -> Bool {
            for inherited in inheritanceClause.inheritedTypes {
                if let suppressed = inherited.type.as(SuppressedTypeSyntax.self) {
                    let typeName = suppressed.type.trimmedDescription
                    if typeName == "Copyable" || typeName.hasSuffix(".Copyable") {
                        return true
                    }
                }
            }
            return false
        }

        private func uncheckedSendablePosition(
            _ inheritanceClause: InheritanceClauseSyntax
        ) -> AbsolutePosition? {
            for inherited in inheritanceClause.inheritedTypes {
                guard let attributed = inherited.type.as(AttributedTypeSyntax.self) else { continue }
                var hasUnchecked = false
                for attribute in attributed.attributes {
                    guard let attr = attribute.as(AttributeSyntax.self) else { continue }
                    if attr.attributeName.trimmedDescription == "unchecked" {
                        hasUnchecked = true
                    }
                }
                guard hasUnchecked else { continue }
                let baseName: String
                if let identifier = attributed.baseType.as(IdentifierTypeSyntax.self) {
                    baseName = identifier.name.text
                } else if let member = attributed.baseType.as(MemberTypeSyntax.self) {
                    baseName = member.name.text
                } else {
                    continue
                }
                if baseName == "Sendable" {
                    return inherited.positionAfterSkippingLeadingTrivia
                }
            }
            return nil
        }

        private func storesNonSendable(_ memberBlock: MemberBlockSyntax) -> Bool {
            for member in memberBlock.members {
                guard let variable = member.decl.as(VariableDeclSyntax.self) else { continue }
                let isTypeLevel = variable.modifiers.contains { modifier in
                    modifier.name.tokenKind == .keyword(.static) || modifier.name.tokenKind == .keyword(.class)
                }
                guard !isTypeLevel, !memoryStructSendableClassMemberIsComputed(variable) else { continue }
                for binding in variable.bindings {
                    guard let type = binding.typeAnnotation?.type else { continue }
                    let finder = MemoryNonSendableStorageTypeFinder(viewMode: .sourceAccurate)
                    finder.walk(type)
                    if finder.found { return true }
                }
            }
            return false
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            guard let inheritanceClause = node.inheritanceClause else {
                return .visitChildren
            }
            guard suppressesCopyable(inheritanceClause) else {
                return .visitChildren
            }
            guard let position = uncheckedSendablePosition(inheritanceClause) else {
                return .visitChildren
            }
            guard !storesNonSendable(node.memberBlock) else {
                return .visitChildren
            }
            matches.append(Lint.Rule.Site(at: position))
            return .visitChildren
        }
    }
#endif
