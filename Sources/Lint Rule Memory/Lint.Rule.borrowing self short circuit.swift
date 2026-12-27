#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `borrowing self short circuit` = Lint.Rule(.`borrowing self short circuit`) { source in
            let visitor = MemoryBorrowingSelfShortCircuitVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal func memoryBorrowingSelfShortCircuitIsBorrowingSelf(
        _ parameter: FunctionParameterSyntax
    ) -> Swift::Bool {
        guard let attributed = parameter.type.as(AttributedTypeSyntax.self) else { return false }
        return attributed.specifiers.contains { specifier in
            specifier.as(SimpleTypeSpecifierSyntax.self)?.specifier.tokenKind == .keyword(.borrowing)
        } && attributed.baseType.as(IdentifierTypeSyntax.self)?.name.text == "Self"
    }

    internal final class MemoryBorrowingSelfShortCircuitVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
            guard node.name.tokenKind == .binaryOperator(node.name.text) else {
                return .visitChildren
            }
            var borrowingSelfNames: Swift::Set<Swift::String> = []
            for parameter in node.signature.parameterClause.parameters {
                if memoryBorrowingSelfShortCircuitIsBorrowingSelf(parameter) {
                    let name = parameter.secondName?.text ?? parameter.firstName.text
                    borrowingSelfNames.insert(name)
                }
            }
            guard !borrowingSelfNames.isEmpty, let body = node.body else { return .visitChildren }
            let finder = MemoryBorrowingSelfShortCircuitFinder(
                viewMode: .sourceAccurate,
                borrowingSelfNames: borrowingSelfNames
            )
            finder.walk(body)
            for position in finder.positions {
                matches.append(Lint.Rule.Site(at: position))
            }
            return .visitChildren
        }
    }
#endif
