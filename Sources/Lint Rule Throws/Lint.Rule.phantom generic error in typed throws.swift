#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Scope
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `phantom generic error in typed throws` = Lint.Rule(
            .`phantom generic error in typed throws`
        ) { source in
            `Throws Phantom Generic Error Visitor`().sites(in: source.tree)
        }
    }

    private let throwsPhantomGenericErrorNames: Set<Swift::String> = ["Error", "Failure"]

    private func throwsPhantomBaseGenericArguments(_ member: MemberTypeSyntax) -> [Swift::String] {
        var base = member.baseType
        while let inner = base.as(MemberTypeSyntax.self), inner.genericArgumentClause == nil { base = inner.baseType }
        let clause = base.as(MemberTypeSyntax.self)?.genericArgumentClause ?? base.as(IdentifierTypeSyntax.self)?.genericArgumentClause
        return clause.map { $0.arguments.map(\.argument.trimmedDescription) } ?? []
    }

    private func throwsPhantomArgumentsAreInScopeParameters(
        _ arguments: [Swift::String],
        inScope: Set<Swift::String>
    ) -> Swift::Bool {
        for argument in arguments where inScope.contains(argument) { return true }
        return false
    }

    private func throwsPhantomLeaf(_ path: some StringProtocol) -> Swift::String {
        path.split(separator: ".").suffix(1).joined()
    }

    private func throwsPhantomDedupKey(_ owner: Swift::String) -> Swift::String {
        throwsPhantomLeaf(owner.prefix { $0 != "<" })
    }

    internal func throwsPhantomGenericParameterNames(
        _ clause: GenericParameterClauseSyntax?
    ) -> [Swift::String] {
        guard let clause else { return [] }
        return clause.parameters.map { $0.name.text }
    }

    private func throwsPhantomUsesParameterSubstantively(
        _ members: MemberBlockItemListSyntax,
        parameter: Swift::String
    ) -> Swift::Bool {
        members.contains { member in
            Lint.Syntax.contains(
                IdentifierTypeSyntax.self,
                in: member,
                skipping: { $0.is(GenericArgumentClauseSyntax.self) },
                where: { $0.name.text == parameter }
            )
        }
    }

    internal struct `Throws Phantom Generic Error Visitor` {}

    extension `Throws Phantom Generic Error Visitor` {

        private struct Match {
            let position: AbsolutePosition
            let owner: Swift::String
            let name: Swift::String
        }

        func sites(in tree: SourceFileSyntax) -> [Lint.Rule.Site] {
            let fileGenerics = throwsPhantomFileGenerics(in: tree)
            var reported: Set<Swift::String> = []
            var sites: [Lint.Rule.Site] = []
            for node in Lint.Syntax.collect(Syntax.self, in: tree) {
                guard let match = site(at: node, fileGenerics: fileGenerics),
                    reported.insert(throwsPhantomDedupKey(match.owner)).inserted
                else { continue }
                sites.append(Lint.Rule.Site(at: match.position, case: match.name))
            }
            return sites
        }

        private func site(
            at node: Syntax,
            fileGenerics: [Swift::String: [Swift::String]]
        ) -> Match? {
            if let declaration = node.as(EnumDeclSyntax.self) {
                return declarationSite(declaration, fileGenerics: fileGenerics)
            }
            if let alias = node.as(TypeAliasDeclSyntax.self) {
                guard alias.name.text == "Failure" else { return nil }
                return checkUseSite(alias.initializer.value, fileGenerics: fileGenerics)
            }
            if let clause = node.as(ThrowsClauseSyntax.self), let type = clause.type {
                return checkUseSite(type, fileGenerics: fileGenerics)
            }
            return nil
        }

        private func declarationSite(
            _ node: EnumDeclSyntax,
            fileGenerics: [Swift::String: [Swift::String]]
        ) -> Match? {
            guard throwsPhantomGenericErrorNames.contains(node.name.text) else { return nil }
            guard throwsPhantomGenericParameterNames(node.genericParameterClause).isEmpty else {
                return nil
            }
            guard hasCases(node.memberBlock.members) else { return nil }

            let (owner, parameters) = enclosingGenericScope(Syntax(node), fileGenerics: fileGenerics)
            guard let owner, !parameters.isEmpty else { return nil }
            for parameter in parameters
            where throwsPhantomUsesParameterSubstantively(
                node.memberBlock.members,
                parameter: parameter
            ) {
                return nil
            }
            return Match(
                position: node.name.positionAfterSkippingLeadingTrivia,
                owner: owner,
                name: "declaration"
            )
        }

        private func checkUseSite(
            _ type: TypeSyntax,
            fileGenerics: [Swift::String: [Swift::String]]
        ) -> Match? {
            guard let member = type.as(MemberTypeSyntax.self), throwsPhantomGenericErrorNames.contains(member.name.text)
            else { return nil }
            let arguments = throwsPhantomBaseGenericArguments(member)
            guard !arguments.isEmpty else { return nil }
            let inScope = inScopeParameters(Syntax(type), fileGenerics: fileGenerics)
            guard throwsPhantomArgumentsAreInScopeParameters(arguments, inScope: inScope) else {
                return nil
            }
            return Match(
                position: type.positionAfterSkippingLeadingTrivia,
                owner: member.baseType.trimmedDescription,
                name: "use site"
            )
        }

        private func hasCases(_ members: MemberBlockItemListSyntax) -> Swift::Bool {
            for member in members where member.decl.is(EnumCaseDeclSyntax.self) { return true }
            return false
        }

        private func enclosingGenericScope(
            _ node: Syntax,
            fileGenerics: [Swift::String: [Swift::String]]
        ) -> (Swift::String?, [Swift::String]) {
            var current = node.parent
            while let parent = current {
                if let decl = Lint.Scope.Declaration.nominal(parent) {
                    let parameters = throwsPhantomGenericParameterNames(decl.genericParameterClause)
                    if !parameters.isEmpty { return (decl.name.text, parameters) }
                }
                if let ext = parent.as(ExtensionDeclSyntax.self) {
                    let path = ext.extendedType.trimmedDescription
                    if let parameters = fileGenerics[throwsPhantomLeaf(path)], !parameters.isEmpty {
                        return (path, parameters)
                    }
                }
                current = parent.parent
            }
            return (nil, [])
        }

        private func inScopeParameters(
            _ node: Syntax,
            fileGenerics: [Swift::String: [Swift::String]]
        ) -> Set<Swift::String> {
            var names: Set<Swift::String> = []
            var current = node.parent
            while let parent = current {
                if let decl = Lint.Scope.Declaration.nominal(parent) {
                    names.formUnion(throwsPhantomGenericParameterNames(decl.genericParameterClause))
                }
                if let decl = parent.as(FunctionDeclSyntax.self) {
                    names.formUnion(throwsPhantomGenericParameterNames(decl.genericParameterClause))
                }
                if let ext = parent.as(ExtensionDeclSyntax.self) {
                    let path = ext.extendedType.trimmedDescription
                    if let parameters = fileGenerics[throwsPhantomLeaf(path)] { names.formUnion(parameters) }
                }
                current = parent.parent
            }
            return names
        }
    }
#endif
