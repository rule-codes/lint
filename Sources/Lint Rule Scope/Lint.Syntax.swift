#if Rule
    public import Lint_Place
    public import Lint
    public import SwiftSyntax

    extension Lint.Syntax {

        public static func leaf(of type: TypeSyntax) -> Swift::String? {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return identifier.name.text
            }
            if let member = type.as(MemberTypeSyntax.self) {
                return member.name.text
            }
            return nil
        }

        public static func property(of expression: ExprSyntax) -> Swift::String? {
            if let reference = expression.as(DeclReferenceExprSyntax.self) { return reference.baseName.text }
            guard let member = expression.as(MemberAccessExprSyntax.self),
                member.base?.as(DeclReferenceExprSyntax.self)?.baseName.tokenKind == .keyword(.self)
            else { return nil }
            return member.declName.baseName.text
        }

        public static func isSendable(_ inherited: InheritedTypeSyntax) -> Swift::Bool {
            var current = inherited.type
            while let attributed = current.as(AttributedTypeSyntax.self) {
                current = attributed.baseType
            }
            return leaf(of: current) == "Sendable"
        }

        public static func isUnchecked(_ inherited: InheritedTypeSyntax) -> Swift::Bool {
            guard let attributed = inherited.type.as(AttributedTypeSyntax.self) else { return false }
            return attributed.attributes.contains { attribute in
                attribute.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "unchecked"
            }
        }

        public static func isFixed(_ sequence: ExprSyntax) -> Swift::Bool {
            if sequence.is(ArrayExprSyntax.self) { return true }
            guard let member = sequence.as(MemberAccessExprSyntax.self) else { return false }
            if member.declName.baseName.text == "lazy", let base = member.base { return isFixed(base) }
            return member.declName.baseName.text == "allCases"
        }

        public static func isDefaulted(_ call: FunctionCallExprSyntax) -> Swift::Bool {
            var current = SwiftSyntax.Syntax(call)
            while let parent = current.parent, parent.is(TryExprSyntax.self) || parent.is(AwaitExprSyntax.self) {
                current = parent
            }
            let next = current.parent?.as(ExprListSyntax.self)?.drop { SwiftSyntax.Syntax($0) != current }.dropFirst().first
            return next?.as(BinaryOperatorExprSyntax.self)?.operator.text == "??"
        }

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
