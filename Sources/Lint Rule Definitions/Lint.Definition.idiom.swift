public import Lint_Place

extension Lint.Definition {
    public static var idiom: [Self] {
        [
            .`counter loop iteration`,
            .`existential parameter`,
            .`fatal error outside tests`,
            .`field copies`,
            .`for loop in result builder`,
            .`intermediate binding then return`,
            .`scan in loop`,
            .`standard sequence forEach`,
            .`statement where expression fits`,
            .`string utf8 scanning`,
            .`unknown default`,
        ]
    }
}
