#if Rule
    internal import SwiftSyntax

    internal final class MemoryBorrowingSelfShortCircuitFinder: SyntaxVisitor {
        let borrowingSelfNames: Swift::Set<Swift::String>
        var positions: [AbsolutePosition] = []

        init(viewMode: SyntaxTreeViewMode, borrowingSelfNames: Swift::Set<Swift::String>) {
            self.borrowingSelfNames = borrowingSelfNames
            super.init(viewMode: viewMode)
        }

        override func visit(_ node: SequenceExprSyntax) -> SyntaxVisitorContinueKind {
            var shortCircuitPositions: [AbsolutePosition] = []
            for element in node.elements {
                if let name = element.as(BinaryOperatorExprSyntax.self)?.operator, name.text == "&&" || name.text == "||" {
                    shortCircuitPositions.append(name.positionAfterSkippingLeadingTrivia)
                }
            }
            if !shortCircuitPositions.isEmpty, node.elements.contains(where: { rootIdentifierIsBorrowingSelf($0) }) {
                positions.append(contentsOf: shortCircuitPositions)
            }
            return .visitChildren
        }

        private func rootIdentifierIsBorrowingSelf(_ node: some SyntaxProtocol) -> Swift::Bool {
            if let decl = node.as(DeclReferenceExprSyntax.self) {
                return borrowingSelfNames.contains(decl.baseName.text)
            }
            if let base = node.as(MemberAccessExprSyntax.self)?.base {
                return rootIdentifierIsBorrowingSelf(base)
            }
            if let call = node.as(FunctionCallExprSyntax.self) {
                return rootIdentifierIsBorrowingSelf(call.calledExpression)
            }
            if let subscriptCall = node.as(SubscriptCallExprSyntax.self) {
                return rootIdentifierIsBorrowingSelf(subscriptCall.calledExpression)
            }
            if let prefix = node.as(PrefixOperatorExprSyntax.self) {
                return rootIdentifierIsBorrowingSelf(prefix.expression)
            }
            if let force = node.as(ForceUnwrapExprSyntax.self) {
                return rootIdentifierIsBorrowingSelf(force.expression)
            }
            if let chain = node.as(OptionalChainingExprSyntax.self) {
                return rootIdentifierIsBorrowingSelf(chain.expression)
            }
            if let tuple = node.as(TupleExprSyntax.self) {
                return tuple.elements.contains { rootIdentifierIsBorrowingSelf($0.expression) }
            }
            if let sequence = node.as(SequenceExprSyntax.self) {
                return sequence.elements.contains { rootIdentifierIsBorrowingSelf($0) }
            }
            return false
        }

        override func visit(_: ClosureExprSyntax) -> SyntaxVisitorContinueKind {
            return .skipChildren
        }
    }
#endif
