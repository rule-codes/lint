#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import Lint_Rule_Scope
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
            guard let inherited = node.inheritanceClause?.inheritedTypes,
                inherited.contains(where: { memoryTypeMentionsSuppressedCopyable($0.type) }),
                let unchecked = inherited.first(where: { Lint.Syntax.isUnchecked($0) && Lint.Syntax.isSendable($0) })
            else {
                return .visitChildren
            }
            let isRawLayout = node.attributes.contains { element in
                element.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "_rawLayout"
            }
            guard !isRawLayout, !storesNonSendable(node.memberBlock) else {
                return .visitChildren
            }
            matches.append(Lint.Rule.Site(unchecked))
            return .visitChildren
        }
    }
#endif
