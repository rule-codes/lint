public import Lint_Place
public import SwiftSyntax

extension Lint.Syntax {

    public enum Scope {}
}

extension Lint.Syntax.Scope {

    @inlinable
    public static func isTopLevel(_ node: some SyntaxProtocol) -> Swift::Bool {
        var current: Syntax? = Syntax(node).parent
        while let ancestor = current {
            if ancestor.is(SourceFileSyntax.self) {
                return true
            }
            if opens(ancestor) { return false }
            current = ancestor.parent
        }
        return false
    }

    public static func opens(_ node: Syntax) -> Swift::Bool {
        Lint.Scope.Declaration.isCallable(node) || Lint.Scope.Declaration.type(node) != nil
            || node.is(ExtensionDeclSyntax.self) || node.is(AccessorBlockSyntax.self) || node.is(ClosureExprSyntax.self)
    }
}
