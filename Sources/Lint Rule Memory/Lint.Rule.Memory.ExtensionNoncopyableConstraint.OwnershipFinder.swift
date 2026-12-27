#if Rule
    internal import SwiftSyntax

    internal final class MemoryExtensionNoncopyableOwnershipFinder: SyntaxVisitor {
        var found = false
        private let extendedNames: Swift::Set<Swift::String>
        init(extendedNames: Swift::Set<Swift::String>) {
            self.extendedNames = extendedNames
            super.init(viewMode: .sourceAccurate)
        }
        private func mentionsExtendedName(_ type: TypeSyntax) -> Swift::Bool {
            let finder = MemoryExtensionNameMentionFinder(names: extendedNames)
            finder.walk(type)
            return finder.found
        }
        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            return .skipChildren
        }
        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            return .skipChildren
        }
        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            return .skipChildren
        }
        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            return .skipChildren
        }
        override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
            let ownsSelf = node.modifiers.contains { Self.takesOwnership($0.name) }
            if ownsSelf && node.genericParameterClause == nil {
                found = true
            }
            check(node.signature.parameterClause.parameters, generics: node.genericParameterClause)
            return ownsSelf ? .skipChildren : .visitChildren
        }
        override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.signature.parameterClause.parameters, generics: node.genericParameterClause)
            return .visitChildren
        }
        override func visit(_ node: SubscriptDeclSyntax) -> SyntaxVisitorContinueKind {
            check(node.parameterClause.parameters, generics: node.genericParameterClause)
            return .visitChildren
        }

        private func check(_ parameters: FunctionParameterListSyntax, generics: GenericParameterClauseSyntax?) {
            for parameter in parameters {
                guard let attributed = parameter.type.as(AttributedTypeSyntax.self),
                    attributed.specifiers.contains(where: { specifier in
                        specifier.as(SimpleTypeSpecifierSyntax.self).map { Self.takesOwnership($0.specifier) } == true
                    })
                else { continue }
                if let identifier = attributed.baseType.as(IdentifierTypeSyntax.self),
                    identifier.genericArgumentClause == nil,
                    Self.genericNames(generics).contains(identifier.name.text)
                {
                    continue
                }
                if mentionsExtendedName(attributed.baseType) { found = true }
            }
        }

        private static func takesOwnership(_ token: TokenSyntax) -> Swift::Bool {
            token.tokenKind == .keyword(.consuming) || token.tokenKind == .keyword(.borrowing)
        }

        private static func genericNames(
            _ clause: GenericParameterClauseSyntax?
        )
            -> Swift::Set<Swift::String>
        {
            guard let clause else { return [] }
            var names: Swift::Set<Swift::String> = []
            for parameter in clause.parameters {
                names.insert(parameter.name.text)
            }
            return names
        }
    }
#endif
