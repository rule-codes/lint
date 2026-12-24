#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions

    extension Lint.Rule {

        public static let `conflicting dependency url` = Lint.Rule(.`conflicting dependency url`) { source in
            Lint.Rule.Package.conflicts(source: source)
        }
    }
#endif
