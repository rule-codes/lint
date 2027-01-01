public import Lint_Place

extension Lint.Definition {
    public static var `try`: [Self] {
        [
            .`try optional`,
            .`unchecked try outside tests`,
        ]
    }
}
