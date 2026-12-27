#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `sending return conditional sendable state` = Lint.Rule(.`sending return conditional sendable state`) { source in
            let visitor = MemorySendingReturnConditionalSendableVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.resolvedMatches()
        }
    }

    internal final class MemorySendingReturnConditionalSendableVisitor: SyntaxVisitor {
        private var matches: [Lint.Rule.Site] = []

        private var enclosingTypes: [Swift::String] = []

        private var gatedParamsByPath: [Swift::String: Swift::Set<Swift::String>] = [:]

        private struct Candidate {
            let type: Swift::String
            let position: AbsolutePosition
            let mentionedNames: Swift::Set<Swift::String>
        }
        private var candidates: [Candidate] = []

        private var currentType: Swift::String { enclosingTypes.joined(separator: ".") }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            enclosingTypes.append(Lint.Syntax.Identifier.unescaped(node.name.text))
            return .visitChildren
        }
        override func visitPost(_: StructDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            enclosingTypes.append(Lint.Syntax.Identifier.unescaped(node.name.text))
            return .visitChildren
        }
        override func visitPost(_: ClassDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            enclosingTypes.append(Lint.Syntax.Identifier.unescaped(node.name.text))
            return .visitChildren
        }
        override func visitPost(_: ActorDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            enclosingTypes.append(Lint.Scope.Declaration.name(type: node.extendedType))
            if node.inheritanceClause?.inheritedTypes.contains(where: { inherited in
                Lint.Syntax.isSendable(inherited) && Lint.Syntax.isUnchecked(inherited)
            }) == true {
                gatedParamsByPath[currentType, default: []].formUnion(
                    sendingConditionalGatedGenericParamNames(node.genericWhereClause)
                )
            }
            return .visitChildren
        }
        override func visitPost(_: ExtensionDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
            guard Lint.Visibility.isDeclared(minimum: .package, in: node.modifiers, orExtensionAround: Syntax(node))
            else {
                return .visitChildren
            }
            if let returnType = node.signature.returnClause?.type {
                recordCandidateIfSending(returnType, at: returnType.positionAfterSkippingLeadingTrivia)
            }
            return .visitChildren
        }

        override func visit(_ node: SubscriptDeclSyntax) -> SyntaxVisitorContinueKind {
            guard Lint.Visibility.isDeclared(minimum: .package, in: node.modifiers, orExtensionAround: Syntax(node))
            else {
                return .visitChildren
            }
            let returnType = node.returnClause.type
            recordCandidateIfSending(returnType, at: returnType.positionAfterSkippingLeadingTrivia)
            return .visitChildren
        }

        private func recordCandidateIfSending(_ type: TypeSyntax, at position: AbsolutePosition) {
            guard let attributed = type.as(AttributedTypeSyntax.self),
                sendingConditionalHasSendingSpecifier(attributed)
            else { return }
            let mentioned = MemorySendingMentionedNameCollector.names(in: attributed.baseType)
            candidates.append(
                Candidate(type: currentType, position: position, mentionedNames: mentioned)
            )
        }

        internal func resolvedMatches() -> [Lint.Rule.Site] {
            for candidate in candidates {
                guard let gated = gatedParamsByPath[candidate.type],
                    !candidate.mentionedNames.isDisjoint(with: gated)
                else { continue }
                matches.append(Lint.Rule.Site(at: candidate.position))
            }
            return matches
        }
    }

    private func sendingConditionalGatedGenericParamNames(
        _ clause: GenericWhereClauseSyntax?
    )
        -> Swift::Set<Swift::String>
    {
        guard let clause else { return [] }
        var names: Swift::Set<Swift::String> = []
        for requirement in clause.requirements {
            guard let conformance = requirement.requirement.as(ConformanceRequirementSyntax.self) else {
                continue
            }
            guard Lint.Scope.Declaration.leaf(conformance.rightType) == "Sendable" else { continue }
            names.insert(Lint.Syntax.Identifier.unescaped(conformance.leftType.trimmedDescription))
        }
        return names
    }

    private func sendingConditionalHasSendingSpecifier(_ type: AttributedTypeSyntax) -> Swift::Bool {
        type.specifiers.contains { specifier in
            specifier.as(SimpleTypeSpecifierSyntax.self)?.specifier.tokenKind == .keyword(.sending)
        }
    }

    private final class MemorySendingMentionedNameCollector: SyntaxVisitor {
        private var names: Swift::Set<Swift::String> = []

        static func names(in type: TypeSyntax) -> Swift::Set<Swift::String> {
            let collector = MemorySendingMentionedNameCollector(viewMode: .sourceAccurate)
            collector.walk(type)
            return collector.names
        }

        override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
            names.insert(Lint.Syntax.Identifier.unescaped(node.name.text))
            return .visitChildren
        }

        override func visit(_: MetatypeTypeSyntax) -> SyntaxVisitorContinueKind {
            .skipChildren
        }
    }
#endif
