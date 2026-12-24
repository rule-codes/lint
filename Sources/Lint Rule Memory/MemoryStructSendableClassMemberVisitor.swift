#if Rule
    import Lint_Place
    internal import Lint
    internal import SwiftSyntax

    internal final class MemoryStructSendableClassMemberVisitor: SyntaxVisitor {
        let declaredClassNames: Swift::Set<Swift::String>
        var matches: [Lint.Rule.Site] = []

        init(declaredClassNames: Swift::Set<Swift::String>) {
            self.declaredClassNames = declaredClassNames
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            guard memoryStructSendableClassMemberUncheckedSendable(node.inheritanceClause) else {
                return .visitChildren
            }
            for member in node.memberBlock.members {
                guard let variable = member.decl.as(VariableDeclSyntax.self) else {
                    continue
                }
                if memoryStructSendableClassMemberIsComputed(variable) {
                    continue
                }
                for binding in variable.bindings {
                    guard let annotation = binding.typeAnnotation else { continue }
                    var isClassType = false
                    if let identifier = annotation.type.as(IdentifierTypeSyntax.self) {
                        isClassType = memoryStructSendableClassMemberIsClassType(
                            identifier.name.text,
                            in: declaredClassNames
                        )
                    } else if let memberType = annotation.type.as(MemberTypeSyntax.self) {
                        let dotted = memberType.trimmedDescription
                        isClassType =
                            memoryStructSendableClassMemberIsClassType(dotted, in: declaredClassNames)
                            || memoryStructSendableClassMemberIsClassType(
                                memberType.name.text,
                                in: declaredClassNames
                            )
                    }
                    if isClassType {
                        matches.append(Lint.Rule.Site(variable.bindingSpecifier))
                    }
                }
            }
            return .visitChildren
        }
    }
#endif
