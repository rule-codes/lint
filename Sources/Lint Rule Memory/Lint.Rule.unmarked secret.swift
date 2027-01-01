#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Definitions

    extension Lint.Rule {
        public static let `unmarked secret` = Lint.Rule(.`unmarked secret`, default: .note) { source in
            `Memory Unmarked Secret Visitor`.sites(in: source.tree, index: source.index)
        }
    }
#endif
