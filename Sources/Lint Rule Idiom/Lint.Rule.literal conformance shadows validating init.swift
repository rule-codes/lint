#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `literal conformance shadows validating init` = Lint.Rule(
            .`literal conformance shadows validating init`
        ) { source in
            let visitor = IdiomLiteralConformanceShadowsValidatingInitVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.resolvedMatches()
        }
    }

    internal final class IdiomLiteralConformanceShadowsValidatingInitVisitor: SyntaxVisitor {
        private var enclosingTypes: [Swift::String] = []
        private var extensionPushCounts: [Swift::Int] = []
        private var conformancePositions: [Swift::String: AbsolutePosition] = [:]
        private var validatingInitializerPaths: Swift::Set<Swift::String> = []

        private var currentType: Swift::String { enclosingTypes.joined(separator: ".") }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            enterType(named: node.name, inheritanceClause: node.inheritanceClause)
            return .visitChildren
        }

        override func visitPost(_: StructDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            enterType(named: node.name, inheritanceClause: node.inheritanceClause)
            return .visitChildren
        }

        override func visitPost(_: ClassDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            enterType(named: node.name, inheritanceClause: node.inheritanceClause)
            return .visitChildren
        }

        override func visitPost(_: EnumDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            enterType(named: node.name, inheritanceClause: node.inheritanceClause)
            return .visitChildren
        }

        override func visitPost(_: ActorDeclSyntax) { _ = enclosingTypes.popLast() }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            let components = qualifiedPathComponents(node.extendedType) ?? ["<unknown>"]
            enclosingTypes.append(contentsOf: components)
            extensionPushCounts.append(components.count)
            recordConformance(node.inheritanceClause)
            return .visitChildren
        }

        override func visitPost(_: ExtensionDeclSyntax) {
            let count = extensionPushCounts.removeLast()
            enclosingTypes.removeLast(count)
        }

        override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
            guard isThrowingStringProtocolInitializer(node) else { return .visitChildren }
            validatingInitializerPaths.insert(currentType)
            return .visitChildren
        }

        internal func resolvedMatches() -> [Lint.Rule.Site] {
            conformancePositions.keys.sorted().compactMap { path in
                guard validatingInitializerPaths.contains(path),
                    let position = conformancePositions[path]
                else { return nil }
                return Lint.Rule.Site(at: position)
            }
        }

        private func enterType(named name: TokenSyntax, inheritanceClause: InheritanceClauseSyntax?) {
            enclosingTypes.append(Lint.Syntax.Identifier.unescaped(name.text))
            recordConformance(inheritanceClause)
        }

        private func recordConformance(_ clause: InheritanceClauseSyntax?) {
            guard let clause else { return }
            for inherited in clause.inheritedTypes
            where isNamed(inherited.type, "ExpressibleByStringLiteral") {
                conformancePositions[currentType] = inherited.type.positionAfterSkippingLeadingTrivia
            }
        }

        private func isThrowingStringProtocolInitializer(
            _ node: InitializerDeclSyntax
        ) -> Swift::Bool {
            guard node.signature.effectSpecifiers?.throwsClause != nil,
                node.signature.parameterClause.parameters.count == 1,
                let parameter = node.signature.parameterClause.parameters.first,
                parameter.firstName.tokenKind == .wildcard,
                let opaque = parameter.type.as(SomeOrAnyTypeSyntax.self),
                opaque.someOrAnySpecifier.tokenKind == .keyword(.some)
            else { return false }
            return isNamed(opaque.constraint, "StringProtocol")
        }

        private func qualifiedPathComponents(_ type: TypeSyntax) -> [Swift::String]? {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return [Lint.Syntax.Identifier.unescaped(identifier.name.text)]
            }
            if let member = type.as(MemberTypeSyntax.self) {
                guard var base = qualifiedPathComponents(member.baseType) else { return nil }
                base.append(Lint.Syntax.Identifier.unescaped(member.name.text))
                return base
            }
            return nil
        }

        private func isNamed(_ type: TypeSyntax, _ name: Swift::String) -> Swift::Bool {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return Lint.Syntax.Identifier.unescaped(identifier.name.text) == name
            }
            if let member = type.as(MemberTypeSyntax.self) {
                return Lint.Syntax.Identifier.unescaped(member.name.text) == name
            }
            return false
        }
    }
#endif
