#if Rule
    internal import Lint
    internal import Lint_Place
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    internal enum `Memory Unsafe Assignment Granularity Visitor` {
    }

    extension `Memory Unsafe Assignment Granularity Visitor` {
        static func sites(in tree: some SyntaxProtocol) -> [Lint.Rule.Site] {
            Lint.Syntax.collect(SequenceExprSyntax.self, in: tree).flatMap(sites(of:))
        }

        private static func sites(of node: SequenceExprSyntax) -> [Lint.Rule.Site] {
            Lint.Syntax.assignments(in: node).compactMap { target, value in
                guard !target.is(UnsafeExprSyntax.self), value.is(UnsafeExprSyntax.self),
                    memoryUnsafeAssignmentGranularityLHSIsUnsafeDestination(target)
                else { return nil }
                return Lint.Rule.Site(value, case: "uncovered destination")
            }
        }
    }
#endif
