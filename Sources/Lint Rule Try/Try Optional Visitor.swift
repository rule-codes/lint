#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Scope
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `try optional` = Lint.Rule(
            .`try optional`,
            suppression: .next
        ) { source in
            Lint.Syntax.collect(TryExprSyntax.self, in: source.tree).compactMap { node in
                guard let mark = node.questionOrExclamationMark,
                    mark.tokenKind == .postfixQuestionMark,
                    !`Try Optional Visitor`.isCleanup(Syntax(node))
                else { return nil }
                return Lint.Rule.Site(mark)
            }
        }
    }

    internal enum `Try Optional Visitor` {
    }

    extension `Try Optional Visitor` {
        static func isCleanup(_ syntax: Syntax) -> Swift::Bool {
            let holder = syntax.ancestorOrSelf { ancestor in
                ancestor.is(DeferStmtSyntax.self) || ancestor.is(ClosureExprSyntax.self) || ancestor.is(FunctionDeclSyntax.self)
                    || ancestor.is(InitializerDeclSyntax.self) || ancestor.is(AccessorDeclSyntax.self) ? ancestor : nil
            }
            return holder?.is(DeferStmtSyntax.self) == true
        }
    }
#endif
