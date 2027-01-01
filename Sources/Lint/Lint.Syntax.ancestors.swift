public import Lint_Place
public import SwiftSyntax

extension Lint.Syntax {
    public static func ancestors(of node: some SyntaxProtocol) -> [Syntax] {
        var ancestors: [Syntax] = []
        while let parent = (ancestors.last ?? Syntax(node)).parent { ancestors.append(parent) }
        return ancestors
    }
}
