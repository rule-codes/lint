public import Lint_Place

#if Rule
    public import Lint
    public import SwiftSyntax

    extension Lint.Syntax {

        public static func walk(
            in root: some SyntaxProtocol,
            visit: (SwiftSyntax.Syntax) -> SyntaxVisitorContinueKind
        ) {
            withoutActuallyEscaping(visit) { escapingVisit in
                let visitor = SyntaxQueryClosureVisitor(visit: escapingVisit)
                visitor.walk(root)
            }
        }

        public static func collect<Node: SyntaxProtocol>(
            _ type: Node.Type,
            in root: some SyntaxProtocol,
            skipping: (SwiftSyntax.Syntax) -> Swift::Bool = { _ in false },
            where predicate: (Node) -> Swift::Bool = { _ in true }
        ) -> [Node] {
            var matches: [Node] = []
            let rootSyntax = SwiftSyntax.Syntax(root)
            walk(in: root) { node in
                if node != rootSyntax && skipping(node) {
                    return .skipChildren
                }
                if let typed = node.as(type), predicate(typed) {
                    matches.append(typed)
                }
                return .visitChildren
            }
            return matches
        }

        public static func first<Node: SyntaxProtocol>(
            _ type: Node.Type,
            in root: some SyntaxProtocol,
            skipping: (SwiftSyntax.Syntax) -> Swift::Bool = { _ in false },
            where predicate: (Node) -> Swift::Bool = { _ in true }
        ) -> Node? {
            var found: Node?
            let rootSyntax = SwiftSyntax.Syntax(root)
            walk(in: root) { node in
                if found != nil { return .skipChildren }
                if node != rootSyntax && skipping(node) {
                    return .skipChildren
                }
                if let typed = node.as(type), predicate(typed) {
                    found = typed
                    return .skipChildren
                }
                return .visitChildren
            }
            return found
        }

        public static func contains<Node: SyntaxProtocol>(
            _ type: Node.Type,
            in root: some SyntaxProtocol,
            skipping: (SwiftSyntax.Syntax) -> Swift::Bool = { _ in false },
            where predicate: (Node) -> Swift::Bool = { _ in true }
        ) -> Swift::Bool {
            first(type, in: root, skipping: skipping, where: predicate) != nil
        }

        public static func records<Node: SyntaxProtocol>(
            for type: Node.Type,
            in source: borrowing Lint.Source.Parsed,
            skipping: (SwiftSyntax.Syntax) -> Swift::Bool = { _ in false },
            where predicate: (Node) -> Swift::Bool = { _ in true },
            severity: Diagnostic.Severity,
            identifier: Swift::String,
            message: (Node) -> Swift::String
        ) -> [Diagnostic.Record] {
            collect(type, in: source.tree, skipping: skipping, where: predicate).map { node in
                Lint.Scope.record(
                    at: node,
                    in: source,
                    severity: severity,
                    identifier: identifier,
                    message: message(node)
                )
            }
        }

        public static func records<Node: SyntaxProtocol>(
            for type: Node.Type,
            in source: borrowing Lint.Source.Parsed,
            skipping: (SwiftSyntax.Syntax) -> Swift::Bool = { _ in false },
            where predicate: (Node) -> Swift::Bool = { _ in true },
            severity: Diagnostic.Severity,
            identifier: Swift::String,
            message: Swift::String
        ) -> [Diagnostic.Record] {
            records(
                for: type,
                in: source,
                skipping: skipping,
                where: predicate,
                severity: severity,
                identifier: identifier,
                message: { _ in message }
            )
        }
    }
#endif
