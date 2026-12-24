#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `noncopyable error` = Lint.Rule(.`noncopyable error`) { source in
            let collector = MemoryErrorNoncopyableExtensionCollector(viewMode: .sourceAccurate)
            collector.walk(source.tree)
            let visitor = MemoryErrorNoncopyableVisitor(
                errorConditions: collector.errorConditions,
                copyableConditions: collector.copyableConditions
            )
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal final class MemoryErrorNoncopyableExtensionCollector: SyntaxVisitor {
        var errorConditions: [Swift::String: [GenericWhereClauseSyntax?]] = [:]
        var copyableConditions: [Swift::String: GenericWhereClauseSyntax] = [:]

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            guard let clause = node.inheritanceClause else { return .visitChildren }
            if clause.inheritedTypes.contains(where: { memoryErrorNoncopyableIsStandard($0.type, named: "Copyable") }) {
                copyableConditions[node.extendedType.trimmedDescription] = node.genericWhereClause
            }
            guard clause.inheritedTypes.contains(where: { memoryErrorNoncopyableIsError($0.type) })
            else { return .visitChildren }
            errorConditions[node.extendedType.trimmedDescription, default: []].append(node.genericWhereClause)
            return .visitChildren
        }
    }

    internal func memoryErrorNoncopyableIsError(_ type: TypeSyntax) -> Bool {
        memoryErrorNoncopyableIsStandard(type, named: "Error")
    }

    internal func memoryErrorNoncopyableIsStandard(_ type: TypeSyntax, named name: Swift::String) -> Bool {
        var current = type
        while let attributed = current.as(AttributedTypeSyntax.self) {
            current = attributed.baseType
        }
        if let identifier = current.as(IdentifierTypeSyntax.self) {
            return identifier.name.text == name
        }
        if let member = current.as(MemberTypeSyntax.self), member.name.text == name,
            let base = member.baseType.as(IdentifierTypeSyntax.self)
        {
            return base.name.text == "Swift"
        }
        return false
    }
#endif
