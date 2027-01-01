public import Lint_Place

extension Lint.Definition {
    public static var `throws`: [Self] {
        [
            .`callback result over throws thunk`,
            .`do throws for typed catch with throw`,
            .`do throws for typed catch`,
            .`hoisted error in public throws`,
            .`phantom generic error in typed throws`,
            .`result wrapper for rethrows shim`,
            .`closure typed throws annotation`,
            .`untyped throws`,
        ]
    }
}
