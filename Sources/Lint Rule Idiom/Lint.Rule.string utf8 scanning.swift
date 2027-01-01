#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Scope
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `string utf8 scanning` = Lint.Rule(.`string utf8 scanning`, default: .error, suppression: .next) { source in
            guard !idiomFileImportsFoundation(source.tree) else {
                return []
            }
            return Lint.Syntax.collect(MemberAccessExprSyntax.self, in: source.tree, where: idiomScansUnicodeScalars)
                .map { Lint.Rule.Site($0.declName.baseName) }
        }
    }

    private let idiomFoundationModuleFamily: Swift::Set<Swift::String> = [
        "Foundation",
        "FoundationEssentials",
        "FoundationNetworking",
        "FoundationXML",
    ]

    internal func idiomFileImportsFoundation(_ tree: SourceFileSyntax) -> Swift::Bool {
        for statement in tree.statements {
            guard let importDecl = statement.item.as(ImportDeclSyntax.self) else { continue }
            if let module = importDecl.path.first?.name.text, idiomFoundationModuleFamily.contains(module) {
                return true
            }
        }
        return false
    }

    private func idiomScansUnicodeScalars(_ node: MemberAccessExprSyntax) -> Swift::Bool {
        guard node.declName.baseName.text == "unicodeScalars" else { return false }
        if let outer = node.parent?.as(MemberAccessExprSyntax.self),
            ["append", "insert", "removeAll", "reserveCapacity"].contains(outer.declName.baseName.text)
        {
            return false
        }
        return !idiomScalarReadConsultsProperties(node) && !idiomDeclarationWorksInCodePoints(Syntax(node))
    }

    internal func idiomScalarReadConsultsProperties(_ node: MemberAccessExprSyntax) -> Swift::Bool {
        var regions: [Syntax] = []
        if let loop = node.parent?.as(ForStmtSyntax.self), loop.sequence.id == ExprSyntax(node).id {
            regions.append(Syntax(loop.body))
            if let filter = loop.whereClause { regions.append(Syntax(filter)) }
        } else if let member = node.parent?.as(MemberAccessExprSyntax.self),
            let call = member.parent?.as(FunctionCallExprSyntax.self),
            call.calledExpression.id == ExprSyntax(member).id
        {
            for argument in call.arguments where argument.expression.is(ClosureExprSyntax.self) {
                regions.append(Syntax(argument.expression))
            }
            if let trailing = call.trailingClosure { regions.append(Syntax(trailing)) }
            for additional in call.additionalTrailingClosures { regions.append(Syntax(additional.closure)) }
        }
        return regions.contains { region in
            region.tokens(viewMode: .sourceAccurate).contains { token in
                token.tokenKind == .identifier("properties")
                    && token.parent?.parent?.is(MemberAccessExprSyntax.self) == true
            }
        }
    }

    internal func idiomDeclarationWorksInCodePoints(_ node: Syntax) -> Swift::Bool {
        var current: Syntax? = node.parent
        var declaration: Syntax?
        var signature: FunctionSignatureSyntax?
        while let candidate = current {
            if let function = candidate.as(FunctionDeclSyntax.self) {
                declaration = candidate
                signature = function.signature
                break
            }
            if let initializer = candidate.as(InitializerDeclSyntax.self) {
                declaration = candidate
                signature = initializer.signature
                break
            }
            if candidate.is(AccessorDeclSyntax.self) || candidate.is(AccessorBlockSyntax.self)
                || candidate.is(DeinitializerDeclSyntax.self)
            {
                declaration = candidate
                break
            }
            current = candidate.parent
        }
        guard let declaration else { return false }
        if let signature, idiomSignatureWorksInCodePoints(signature) { return true }
        return declaration.tokens(viewMode: .sourceAccurate).contains { token in
            guard token.parent?.parent?.is(MemberAccessExprSyntax.self) == true,
                token.tokenKind == .identifier("value")
            else { return false }
            var around: Syntax? = token.parent?.parent?.parent
            while let candidate = around, !candidate.is(CodeBlockItemSyntax.self), !candidate.is(ConditionElementSyntax.self) {
                if let sequence = candidate.as(SequenceExprSyntax.self) {
                    return sequence.elements.contains { $0.is(IntegerLiteralExprSyntax.self) }
                        || sequence.tokens(viewMode: .sourceAccurate).contains {
                            if case .integerLiteral = $0.tokenKind { return true }
                            return false
                        }
                }
                if let call = candidate.as(FunctionCallExprSyntax.self) {
                    return call.calledExpression.tokens(viewMode: .sourceAccurate).contains {
                        if case .integerLiteral = $0.tokenKind { return true }
                        return false
                    }
                }
                around = candidate.parent
            }
            return false
        }
    }

    internal func idiomSignatureWorksInCodePoints(_ signature: FunctionSignatureSyntax) -> Swift::Bool {
        func names(_ node: some SyntaxProtocol) -> Swift::Bool { node.trimmedDescription.contains("Unicode.Scalar") }
        if let returned = signature.returnClause, names(returned) { return true }
        return signature.parameterClause.parameters.contains { parameter in
            names(parameter.type) && parameter.type.tokens(viewMode: .sourceAccurate).contains { $0.tokenKind == .arrow }
        }
    }
#endif
