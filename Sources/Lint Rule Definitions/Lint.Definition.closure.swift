public import Lint_Place

extension Lint.Definition {
    public static var closure: [Self] {
        [
            .`configuration before content`,
            .`lifecycle order`,
            .`parameter position`,
            .`unlabeled lifecycle closure`,
        ]
    }
}
