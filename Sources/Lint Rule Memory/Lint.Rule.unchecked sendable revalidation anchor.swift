#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Definitions

    extension Lint.Rule {
        public static let `unchecked sendable revalidation anchor` = Lint.Rule(.`unchecked sendable revalidation anchor`) { source in
            `Memory Unchecked Sendable Revalidation Anchor Visitor`.found(in: source.tree)
        }
    }
#endif
