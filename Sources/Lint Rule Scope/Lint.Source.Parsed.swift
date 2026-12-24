#if Rule
    public import Lint_Place
    public import Lint
    public import SwiftSyntax

    extension Lint.Source.Parsed {

        public func records<Node: SyntaxProtocol>(
            for type: Node.Type,
            skipping: (SwiftSyntax.Syntax) -> Swift::Bool = { _ in false },
            where predicate: (Node) -> Swift::Bool = { _ in true },
            severity: Diagnostic.Severity,
            identifier: Swift::String,
            message: (Node) -> Swift::String
        ) -> [Diagnostic.Record] {
            Lint.Syntax.records(
                for: type,
                in: self,
                skipping: skipping,
                where: predicate,
                severity: severity,
                identifier: identifier,
                message: message
            )
        }

        public func records<Node: SyntaxProtocol>(
            for type: Node.Type,
            skipping: (SwiftSyntax.Syntax) -> Swift::Bool = { _ in false },
            where predicate: (Node) -> Swift::Bool = { _ in true },
            severity: Diagnostic.Severity,
            identifier: Swift::String,
            message: Swift::String
        ) -> [Diagnostic.Record] {
            Lint.Syntax.records(
                for: type,
                in: self,
                skipping: skipping,
                where: predicate,
                severity: severity,
                identifier: identifier,
                message: message
            )
        }
    }

    final class SyntaxQueryClosureVisitor: SyntaxAnyVisitor {
        let handler: (SwiftSyntax.Syntax) -> SyntaxVisitorContinueKind

        init(visit: @escaping (SwiftSyntax.Syntax) -> SyntaxVisitorContinueKind) {
            self.handler = visit
            super.init(viewMode: .sourceAccurate)
        }

        override func visitAny(_ node: SwiftSyntax.Syntax) -> SyntaxVisitorContinueKind {
            handler(node)
        }
    }
#endif
