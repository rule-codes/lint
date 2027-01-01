public import Lint_Place
public import SwiftSyntax

extension Lint.Syntax {
    public static func assignments(in sequence: SequenceExprSyntax) -> [(target: ExprSyntax, value: ExprSyntax)] {
        var found: [(target: ExprSyntax, value: ExprSyntax)] = []
        var previous: ExprSyntax?
        var target: ExprSyntax?
        for element in sequence.elements {
            if let target { found.append((target, element)) }
            target = element.is(AssignmentExprSyntax.self) ? previous : nil
            previous = element
        }
        return found
    }
}
